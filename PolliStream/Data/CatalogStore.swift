import Foundation
import Observation

struct HomeFeed {
    var featured: [VodStream] = []
    var movies: [VodStream] = []
    var series: [Series] = []
    var live: [LiveStream] = []
    var moviesCategory: Category?
    var seriesCategory: Category?
    var liveCategory: Category?

    var isEmpty: Bool {
        featured.isEmpty && movies.isEmpty && series.isEmpty && live.isEmpty
    }
}

/// Catálogo de una cuenta, cargado por categorías.
///
/// El panel de referencia devuelve >5 MB en `get_vod_streams` completo, ignora
/// `limit` y `search`, y `get_series` sin filtro agota el tiempo. Por eso todo
/// se pide con `category_id` y se cachea en memoria por sesión.
@MainActor
@Observable
final class CatalogStore {
    let credentials: XtreamCredentials
    private let api: XtreamAPI

    private(set) var liveCategories: [Category] = []
    private(set) var movieCategories: [Category] = []
    private(set) var seriesCategories: [Category] = []

    private(set) var home = HomeFeed()
    private(set) var isLoadingHome = false
    private(set) var homeError: String?
    private(set) var isTaxonomyLoaded = false

    private(set) var liveCache: [String: [LiveStream]] = [:]
    private(set) var movieCache: [String: [VodStream]] = [:]
    private(set) var seriesCache: [String: [Series]] = [:]

    private(set) var loadingCategories: Set<String> = []

    init(credentials: XtreamCredentials) {
        self.credentials = credentials
        self.api = XtreamAPI(credentials: credentials)
    }

    // MARK: - Taxonomía

    func loadTaxonomy() async {
        guard !isTaxonomyLoaded else { return }

        // Secuencial a propósito: si una llamada falla, las demás deben cargar
        // igualmente. Las categorías responden rápido incluso en paneles lentos.
        let liveResult = (try? await api.liveCategories()) ?? []
        let movieResult = (try? await api.vodCategories()) ?? []
        let seriesResult = (try? await api.seriesCategories()) ?? []

        liveCategories = liveResult
        movieCategories = movieResult
        seriesCategories = seriesResult

        if !liveResult.isEmpty || !movieResult.isEmpty || !seriesResult.isEmpty {
            isTaxonomyLoaded = true
        } else {
            homeError = "No se pudo leer el catálogo del servidor."
        }
    }

    // MARK: - Inicio

    func loadHome() async {
        guard !isLoadingHome, home.isEmpty else { return }
        isLoadingHome = true
        homeError = nil

        await loadTaxonomy()

        await loadHomeMovies()
        await loadHomeSeries()
        await loadHomeLive()

        if home.isEmpty, homeError == nil {
            homeError = "El servidor no devolvió contenido para mostrar."
        }
        isLoadingHome = false
    }

    func refreshHome() async {
        home = HomeFeed()
        movieCache = [:]
        seriesCache = [:]
        liveCache = [:]
        await loadHome()
    }

    private func loadHomeMovies() async {
        guard let category = pick(movieCategories, preferred: ["estrenos", "cine", "pelicula"]) else {
            return
        }
        do {
            let items = try await loadMovies(categoryID: category.id)
            let sorted = items.sorted { ($0.added ?? .distantPast) > ($1.added ?? .distantPast) }
            home.moviesCategory = category
            home.movies = Array(sorted.prefix(40))
            home.featured = Array(sorted.filter { $0.posterURL != nil }.prefix(8))
        } catch {
            homeError = error.localizedDescription
        }
    }

    private func loadHomeSeries() async {
        guard let category = pick(seriesCategories, preferred: ["estrenos", "netflix", "serie"]) else {
            return
        }
        do {
            let items = try await loadSeries(categoryID: category.id)
            home.seriesCategory = category
            home.series = Array(items.prefix(30))
        } catch {
            homeError = error.localizedDescription
        }
    }

    private func loadHomeLive() async {
        guard let category = pick(liveCategories, preferred: ["deporte", "cine", "24/7", "infantil", "general"]) else {
            return
        }
        do {
            let items = try await loadLive(categoryID: category.id)
            home.liveCategory = category
            home.live = Array(items.prefix(24))
        } catch {
            homeError = error.localizedDescription
        }
    }

    // MARK: - Carga por categoría

    func loadLive(categoryID: String) async throws -> [LiveStream] {
        if let cached = liveCache[categoryID] { return cached }
        loadingCategories.insert("live-\(categoryID)")
        defer { loadingCategories.remove("live-\(categoryID)") }

        let items = try await api.liveStreams(categoryID: categoryID)
        liveCache[categoryID] = items
        return items
    }

    func loadMovies(categoryID: String) async throws -> [VodStream] {
        if let cached = movieCache[categoryID] { return cached }
        loadingCategories.insert("movie-\(categoryID)")
        defer { loadingCategories.remove("movie-\(categoryID)") }

        let items = try await api.vodStreams(categoryID: categoryID)
        movieCache[categoryID] = items
        return items
    }

    func loadSeries(categoryID: String) async throws -> [Series] {
        if let cached = seriesCache[categoryID] { return cached }
        loadingCategories.insert("series-\(categoryID)")
        defer { loadingCategories.remove("series-\(categoryID)") }

        let items = try await api.series(categoryID: categoryID)
        seriesCache[categoryID] = items
        return items
    }

    // MARK: - Detalle

    func vodInfo(vodID: String) async throws -> VodInfo {
        try await api.vodInfo(vodID: vodID)
    }

    func seriesInfo(seriesID: String) async throws -> SeriesInfo {
        try await api.seriesInfo(seriesID: seriesID)
    }

    func shortEpg(streamID: String) async -> [EpgProgram] {
        (try? await api.shortEpg(streamID: streamID)) ?? []
    }

    // MARK: - Búsqueda

    /// Solo sobre lo ya cargado en esta sesión (por categoría). El panel no
    /// soporta búsqueda global sin descargar el catálogo completo.
    func search(query: String) -> (movies: [VodStream], series: [Series], live: [LiveStream]) {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard text.count >= 2 else { return ([], [], []) }

        let movies = unique(movieCache.values.flatMap { $0 })
            .filter { $0.name.lowercased().contains(text) }
            .prefix(40)
        let series = unique(seriesCache.values.flatMap { $0 })
            .filter { $0.name.lowercased().contains(text) }
            .prefix(40)
        let live = unique(liveCache.values.flatMap { $0 })
            .filter { $0.name.lowercased().contains(text) }
            .prefix(40)

        return (Array(movies), Array(series), Array(live))
    }

    var loadedMovieCount: Int { unique(movieCache.values.flatMap { $0 }).count }
    var loadedSeriesCount: Int { unique(seriesCache.values.flatMap { $0 }).count }
    var loadedLiveCount: Int { unique(liveCache.values.flatMap { $0 }).count }

    // MARK: - Utilidades

    func visibleCategories(_ categories: [Category], hideAdult: Bool) -> [Category] {
        categories.filter { category in
            !category.isSeparator && (!hideAdult || !category.isAdult)
        }
    }

    private func pick(_ categories: [Category], preferred: [String]) -> Category? {
        let usable = categories.filter { !$0.isSeparator && !$0.isAdult }
        for keyword in preferred {
            if let match = usable.first(where: { $0.name.lowercased().contains(keyword) }) {
                return match
            }
        }
        return usable.first
    }

    private func unique<T: Identifiable>(_ items: [T]) -> [T] {
        var seen = Set<String>()
        var result: [T] = []
        for item in items {
            let key = String(describing: item.id)
            if seen.insert(key).inserted {
                result.append(item)
            }
        }
        return result
    }
}
