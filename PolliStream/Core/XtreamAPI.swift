import Foundation

enum XtreamError: LocalizedError, Equatable {
    case badServer
    case network(String)
    case http(Int)
    case decoding
    case notActive(String?)
    case timeout

    var errorDescription: String? {
        switch self {
        case .badServer:
            return "La dirección del servidor no es válida."
        case .network(let detail):
            return "No se pudo conectar con el servidor: \(detail)"
        case .http(let code):
            return "El servidor respondió con el código \(code)."
        case .decoding:
            return "La respuesta del servidor no tiene el formato esperado."
        case .notActive(let status):
            if let status, !status.isEmpty {
                return "La cuenta no está activa (\(status))."
            }
            return "La cuenta no está activa. Revisa usuario y contraseña."
        case .timeout:
            return "El servidor tardó demasiado en responder. Inténtalo de nuevo."
        }
    }
}

/// Cliente de `player_api.php`.
///
/// Todo se pide **por categoría**: el panel de referencia ignora `limit` y
/// `search`, y el catálogo completo supera los 5 MB. Ver docs/02.
actor XtreamAPI {
    private let credentials: XtreamCredentials
    private let session: URLSession

    init(credentials: XtreamCredentials) {
        self.credentials = credentials

        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 45
        configuration.timeoutIntervalForResource = 120
        configuration.waitsForConnectivity = true
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.httpAdditionalHeaders = ["User-Agent": "PolliStream-iOS/1.0"]
        self.session = URLSession(configuration: configuration)
    }

    // MARK: - Login

    @discardableResult
    func login() async throws -> LoginResponse {
        let payload: LoginResponse = try await decode(LoginResponse.self, items: [])
        guard payload.isActive else {
            throw XtreamError.notActive(payload.userInfo?.status)
        }
        return payload
    }

    // MARK: - Categorías

    func liveCategories() async throws -> [Category] {
        try await categories(action: "get_live_categories")
    }

    func vodCategories() async throws -> [Category] {
        try await categories(action: "get_vod_categories")
    }

    func seriesCategories() async throws -> [Category] {
        try await categories(action: "get_series_categories")
    }

    // MARK: - En vivo

    func liveStreams(categoryID: String) async throws -> [LiveStream] {
        let result = try await list(LiveStream.self, items: [
            URLQueryItem(name: "action", value: "get_live_streams"),
            URLQueryItem(name: "category_id", value: categoryID)
        ])
        return result.filter { !$0.id.isEmpty }
    }

    /// `get_short_epg` suele venir vacío en muchos paneles; la UI lo trata como
    /// información opcional.
    func shortEpg(streamID: String, limit: Int = 3) async throws -> [EpgProgram] {
        let listing = try await decode(EpgListing.self, items: [
            URLQueryItem(name: "action", value: "get_short_epg"),
            URLQueryItem(name: "stream_id", value: streamID),
            URLQueryItem(name: "limit", value: String(limit))
        ])
        return listing.listings
    }

    // MARK: - Películas

    func vodStreams(categoryID: String) async throws -> [VodStream] {
        let result = try await list(VodStream.self, items: [
            URLQueryItem(name: "action", value: "get_vod_streams"),
            URLQueryItem(name: "category_id", value: categoryID)
        ])
        return result.filter { !$0.id.isEmpty }
    }

    func vodInfo(vodID: String) async throws -> VodInfo {
        try await decode(VodInfo.self, items: [
            URLQueryItem(name: "action", value: "get_vod_info"),
            URLQueryItem(name: "vod_id", value: vodID)
        ])
    }

    // MARK: - Series

    func series(categoryID: String) async throws -> [Series] {
        let result = try await list(Series.self, items: [
            URLQueryItem(name: "action", value: "get_series"),
            URLQueryItem(name: "category_id", value: categoryID)
        ])
        return result.filter { !$0.id.isEmpty }
    }

    func seriesInfo(seriesID: String) async throws -> SeriesInfo {
        try await decode(SeriesInfo.self, items: [
            URLQueryItem(name: "action", value: "get_series_info"),
            URLQueryItem(name: "series_id", value: seriesID)
        ])
    }

    // MARK: - Transporte

    private func categories(action: String) async throws -> [Category] {
        let result = try await list(Category.self, items: [
            URLQueryItem(name: "action", value: action)
        ])
        return result.filter { !$0.id.isEmpty }
    }

    private func endpoint(items: [URLQueryItem]) throws -> URL {
        guard let base = credentials.baseURL else { throw XtreamError.badServer }
        let path = base.appendingPathComponent("player_api.php")
        guard var components = URLComponents(url: path, resolvingAgainstBaseURL: false) else {
            throw XtreamError.badServer
        }
        components.queryItems = [
            URLQueryItem(name: "username", value: credentials.username),
            URLQueryItem(name: "password", value: credentials.password)
        ] + items
        guard let url = components.url else { throw XtreamError.badServer }
        return url
    }

    private func request(items: [URLQueryItem]) async throws -> Data {
        let url = try endpoint(items: items)
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse else {
                throw XtreamError.network("respuesta sin HTTP")
            }
            guard (200..<300).contains(http.statusCode) else {
                throw XtreamError.http(http.statusCode)
            }
            return data
        } catch let error as XtreamError {
            throw error
        } catch let error as URLError {
            if error.code == .timedOut { throw XtreamError.timeout }
            throw XtreamError.network(error.localizedDescription)
        } catch {
            throw XtreamError.network(error.localizedDescription)
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, items: [URLQueryItem]) async throws -> T {
        let data = try await request(items: items)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw XtreamError.decoding
        }
    }

    /// Algunos paneles devuelven `{}` en lugar de `[]` para una categoría vacía.
    private func list<E: Decodable>(_ element: E.Type, items: [URLQueryItem]) async throws -> [E] {
        let data = try await request(items: items)
        if let result = try? JSONDecoder().decode([E].self, from: data) {
            return result
        }
        if let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
           object.isEmpty {
            return []
        }
        throw XtreamError.decoding
    }
}
