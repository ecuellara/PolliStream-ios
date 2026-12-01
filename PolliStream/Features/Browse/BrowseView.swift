import SwiftUI

enum BrowseKind: Hashable {
    case movie
    case series

    var title: String {
        self == .movie ? "Películas" : "Series"
    }

    var emptyMessage: String {
        self == .movie
            ? "Esta categoría no tiene películas."
            : "Esta categoría no tiene series."
    }
}

struct BrowseView: View {
    let kind: BrowseKind

    @Environment(\.theme) private var theme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(CatalogStore.self) private var catalog
    @Environment(SettingsStore.self) private var settings

    @State private var selection: String?
    @State private var movies: [VodStream] = []
    @State private var series: [Series] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var query = ""

    private var visibleCategories: [Category] {
        let all = kind == .movie ? catalog.movieCategories : catalog.seriesCategories
        return catalog.visibleCategories(all, hideAdult: settings.hideAdult)
    }

    private var posterWidth: CGFloat { sizeClass == .compact ? 104 : 132 }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: posterWidth), spacing: 14, alignment: .top)]
    }

    private var filteredMovies: [VodStream] {
        guard !query.isEmpty else { return movies }
        return movies.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private var filteredSeries: [Series] {
        guard !query.isEmpty else { return series }
        return series.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private var isEmpty: Bool {
        kind == .movie ? filteredMovies.isEmpty : filteredSeries.isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CategoryChips(categories: visibleCategories, selection: $selection, allowsAll: false)
                    .padding(.horizontal, 20)

                content

                if !isLoading, errorMessage == nil, !isEmpty {
                    Text("\(kind == .movie ? filteredMovies.count : filteredSeries.count) títulos en esta categoría")
                        .font(.caption2)
                        .foregroundStyle(theme.textSecondary)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)
                }
            }
            .padding(.top, 8)
        }
        .background(theme.background.ignoresSafeArea())
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $query, prompt: "Buscar en esta categoría")
        .task {
            await catalog.loadTaxonomy()
            if selection == nil {
                selection = visibleCategories.first?.id
            }
        }
        .task(id: selection) {
            await loadItems()
        }
    }

    @ViewBuilder
    private var content: some View {
        if selection == nil || (isLoading && isEmpty) {
            ProgressView()
                .tint(theme.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 80)
        } else if let errorMessage {
            MessageState(
                icon: "wifi.exclamationmark",
                title: "No se pudo cargar",
                message: errorMessage,
                retryTitle: "Reintentar",
                retry: { Task { await loadItems(force: true) } }
            )
        } else if isEmpty {
            MessageState(
                icon: query.isEmpty ? "film" : "magnifyingglass",
                title: query.isEmpty ? "Sin resultados" : "Nada coincide con «\(query)»",
                message: query.isEmpty ? kind.emptyMessage : "Prueba con otra palabra."
            )
        } else if kind == .movie {
            LazyVGrid(columns: columns, alignment: .leading, spacing: 18) {
                ForEach(filteredMovies) { movie in
                    NavigationLink(value: Route.movie(movie)) {
                        PosterCard(
                            title: movie.name,
                            posterURL: movie.posterURL,
                            subtitle: movie.year,
                            badge: movie.displayRating,
                            width: posterWidth
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        } else {
            LazyVGrid(columns: columns, alignment: .leading, spacing: 18) {
                ForEach(filteredSeries) { show in
                    NavigationLink(value: Route.series(show)) {
                        PosterCard(
                            title: show.name,
                            posterURL: show.coverURL,
                            subtitle: show.year,
                            badge: show.rating > 0 ? String(format: "%.1f", show.rating) : nil,
                            width: posterWidth
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
    }

    @MainActor
    private func loadItems(force: Bool = false) async {
        guard let categoryID = selection, !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            if force {
                if kind == .movie {
                    movies = try await catalog.loadMovies(categoryID: categoryID)
                } else {
                    series = try await catalog.loadSeries(categoryID: categoryID)
                }
            } else if kind == .movie, movies.isEmpty {
                movies = try await catalog.loadMovies(categoryID: categoryID)
            } else if kind == .series, series.isEmpty {
                series = try await catalog.loadSeries(categoryID: categoryID)
            }
        } catch {
            errorMessage = error.localizedDescription
            if kind == .movie { movies = [] } else { series = [] }
        }
    }
}
