import Foundation

// MARK: - SesiÃ³n

struct XtreamCredentials: Codable, Hashable, Identifiable {
    let server: String
    let username: String
    let password: String

    var id: String { "\(username)@\(server)" }

    init(server: String, username: String, password: String) {
        self.server = XtreamCredentials.normalize(server)
        self.username = username.trimmingCharacters(in: .whitespacesAndNewlines)
        self.password = password
    }

    static func normalize(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = value.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") {
            value = "http://" + value
        }
        while value.hasSuffix("/") {
            value.removeLast()
        }
        return value
    }

    var baseURL: URL? { URL(string: server) }
}

// MARK: - Preferencias

enum LiveStreamFormat: String, Codable, CaseIterable, Identifiable {
    case auto, hls, ts

    var id: String { rawValue }

    var fileExtension: String { self == .ts ? "ts" : "m3u8" }

    var label: String {
        switch self {
        case .auto: return "AutomÃ¡tico (HLS)"
        case .hls: return "HLS (.m3u8)"
        case .ts: return "TS (.ts, requiere VLC)"
        }
    }
}

enum VideoQuality: String, Codable, CaseIterable, Identifiable {
    case auto, sd, hd, fhd

    var id: String { rawValue }

    var queryParam: String? {
        switch self {
        case .auto: return nil
        case .sd: return "480"
        case .hd: return "720"
        case .fhd: return "1080"
        }
    }
}

enum ThemePalette: String, Codable, CaseIterable, Identifiable {
    case stream, red, cyanPurple, gold, emerald, midnight

    var id: String { rawValue }

    var label: String {
        switch self {
        case .stream: return "Stream (menta)"
        case .red: return "Rojo cine"
        case .cyanPurple: return "Cian y pÃºrpura"
        case .gold: return "Oro premium"
        case .emerald: return "Esmeralda"
        case .midnight: return "Azul elÃ©ctrico"
        }
    }
}

enum MediaKind: String, Codable, Hashable {
    case live, movie, series
}

// MARK: - DecodificaciÃ³n tolerante

extension KeyedDecodingContainer {
    func looseString(_ key: Key) -> String {
        if let value = try? decode(String.self, forKey: key) { return value }
        if let value = try? decode(Int.self, forKey: key) { return String(value) }
        if let value = try? decode(Double.self, forKey: key) { return String(Int(value)) }
        return ""
    }

    func looseOptionalString(_ key: Key) -> String? {
        let value = looseString(key)
        return value.isEmpty ? nil : value
    }

    func looseBool(_ key: Key) -> Bool {
        if let value = try? decode(Bool.self, forKey: key) { return value }
        if let value = try? decode(Int.self, forKey: key) { return value != 0 }
        if let value = try? decode(String.self, forKey: key) {
            return ["1", "true", "yes"].contains(value.lowercased())
        }
        return false
    }

    func looseInt(_ key: Key) -> Int? {
        if let value = try? decode(Int.self, forKey: key) { return value }
        if let value = try? decode(Double.self, forKey: key) { return Int(value) }
        if let value = try? decode(String.self, forKey: key) { return Int(value) }
        return nil
    }

    func looseDouble(_ key: Key) -> Double? {
        if let value = try? decode(Double.self, forKey: key) { return value }
        if let value = try? decode(Int.self, forKey: key) { return Double(value) }
        if let value = try? decode(String.self, forKey: key) { return Double(value) }
        return nil
    }
}

// MARK: - Login

struct LoginResponse: Decodable {
    struct UserInfo: Decodable {
        let username: String
        let status: String
        let message: String?
        let expDate: String?
        let maxConnections: String?
        let activeConnections: String?
        let allowedOutputFormats: [String]
        let isTrial: Bool

        private enum CodingKeys: String, CodingKey {
            case username, status, message
            case expDate = "exp_date"
            case maxConnections = "max_connections"
            case activeConnections = "active_cons"
            case allowedOutputFormats = "allowed_output_formats"
            case isTrial = "is_trial"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            username = container.looseString(.username)
            status = container.looseString(.status)
            message = container.looseOptionalString(.message)
            expDate = container.looseOptionalString(.expDate)
            maxConnections = container.looseOptionalString(.maxConnections)
            activeConnections = container.looseOptionalString(.activeConnections)
            allowedOutputFormats = (try? container.decode([String].self, forKey: .allowedOutputFormats)) ?? []
            isTrial = container.looseBool(.isTrial)
        }
    }

    struct ServerInfo: Decodable {
        let url: String
        let port: String
        let httpsPort: String?
        let serverProtocol: String

        private enum CodingKeys: String, CodingKey {
            case url, port
            case httpsPort = "https_port"
            case serverProtocol = "server_protocol"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            url = container.looseString(.url)
            port = container.looseString(.port)
            httpsPort = container.looseOptionalString(.httpsPort)
            serverProtocol = container.looseString(.serverProtocol)
        }
    }

    let userInfo: UserInfo?
    let serverInfo: ServerInfo?

    private enum CodingKeys: String, CodingKey {
        case userInfo = "user_info"
        case serverInfo = "server_info"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        userInfo = try? container.decode(UserInfo.self, forKey: .userInfo)
        serverInfo = try? container.decode(ServerInfo.self, forKey: .serverInfo)
    }

    var isActive: Bool {
        (userInfo?.status ?? "").lowercased() == "active"
    }

    var expiryDate: Date? {
        guard let raw = userInfo?.expDate, let seconds = TimeInterval(raw), seconds > 0 else {
            return nil
        }
        return Date(timeIntervalSince1970: seconds)
    }
}

// MARK: - CatÃ¡logo

struct Category: Identifiable, Hashable, Decodable {
    let id: String
    let name: String

    private enum CodingKeys: String, CodingKey {
        case categoryId = "category_id"
        case categoryName = "category_name"
    }

    init(id: String, name: String) {
        self.id = id
        self.name = name
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.looseString(.categoryId)
        let rawName = container.looseString(.categoryName)
        name = rawName.isEmpty ? "Sin nombre" : rawName
    }

    /// Los proveedores suelen dejar categorÃ­as de relleno (separadores con
    /// emojis) y categorÃ­as para adultos. La app las oculta por defecto.
    var isSeparator: Bool {
        let stripped = name.trimmingCharacters(in: CharacterSet(charactersIn: "-â€”â€“âœ¨âœ…âš ï¸â„¹ï¸âŒðŸ…°ï¸ "))
        return stripped.count < 3 || name.contains("---") || name.contains("âœ¨-")
    }

    var isAdult: Bool {
        let lower = name.lowercased()
        let keywords = ["adulto", "+18", "18+", "xxx", "erot", "porno", "playboy"]
        return keywords.contains { lower.contains($0) }
    }
}

struct LiveStream: Identifiable, Hashable, Decodable {
    let id: String
    let name: String
    let iconURL: URL?
    let categoryID: String?
    let epgChannelID: String?
    let archive: Bool

    private enum CodingKeys: String, CodingKey {
        case streamId = "stream_id"
        case name
        case streamIcon = "stream_icon"
        case categoryId = "category_id"
        case epgChannelId = "epg_channel_id"
        case tvArchive = "tv_archive"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.looseString(.streamId)
        let rawName = container.looseString(.name)
        name = rawName.isEmpty ? "Canal" : rawName
        iconURL = container.looseOptionalString(.streamIcon).flatMap { URL(string: $0) }
        categoryID = container.looseOptionalString(.categoryId)
        epgChannelID = container.looseOptionalString(.epgChannelId)
        archive = container.looseBool(.tvArchive)
    }
}

struct VodStream: Identifiable, Hashable, Decodable {
    let id: String
    let name: String
    let posterURL: URL?
    let categoryID: String?
    let containerExtension: String
    let rating: Double
    let year: String?
    let genre: String?
    let plot: String?
    let added: Date?

    private enum CodingKeys: String, CodingKey {
        case streamId = "stream_id"
        case name
        case title
        case streamIcon = "stream_icon"
        case categoryId = "category_id"
        case containerExtension = "container_extension"
        case rating
        case rating5 = "rating_5based"
        case year, genre, plot
        case added
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.looseString(.streamId)

        let rawName = container.looseString(.name)
        let rawTitle = container.looseString(.title)
        name = rawName.isEmpty ? (rawTitle.isEmpty ? "Sin tÃ­tulo" : rawTitle) : rawName

        posterURL = container.looseOptionalString(.streamIcon).flatMap { URL(string: $0) }
        categoryID = container.looseOptionalString(.categoryId)

        let rawExtension = container.looseString(.containerExtension)
        containerExtension = rawExtension.isEmpty ? "mp4" : rawExtension

        let rawRating = container.looseDouble(.rating) ?? 0
        if rawRating > 0 {
            rating = rawRating
        } else {
            rating = (container.looseDouble(.rating5) ?? 0) * 2
        }

        year = container.looseOptionalString(.year)
        genre = container.looseOptionalString(.genre)
        plot = container.looseOptionalString(.plot)

        if let seconds = container.looseDouble(.added), seconds > 0 {
            added = Date(timeIntervalSince1970: seconds)
        } else {
            added = nil
        }
    }

    var displayRating: String? {
        rating > 0 ? String(format: "%.1f", rating) : nil
    }
}

struct Series: Identifiable, Hashable, Decodable {
    let id: String
    let name: String
    let coverURL: URL?
    let backdropURL: URL?
    let categoryID: String?
    let plot: String?
    let genre: String?
    let year: String?
    let rating: Double

    private enum CodingKeys: String, CodingKey {
        case seriesId = "series_id"
        case name, title, cover, plot, genre, year, rating
        case backdropPath = "backdrop_path"
        case categoryId = "category_id"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.looseString(.seriesId)

        let rawName = container.looseString(.name)
        let rawTitle = container.looseString(.title)
        name = rawName.isEmpty ? (rawTitle.isEmpty ? "Serie" : rawTitle) : rawName

        coverURL = container.looseOptionalString(.cover).flatMap { URL(string: $0) }

        let backdrops = (try? container.decode([String].self, forKey: .backdropPath)) ?? []
        backdropURL = backdrops.first.flatMap { URL(string: $0) }

        categoryID = container.looseOptionalString(.categoryId)
        plot = container.looseOptionalString(.plot)
        genre = container.looseOptionalString(.genre)
        year = container.looseOptionalString(.year)
        rating = container.looseDouble(.rating) ?? 0
    }
}

struct Episode: Identifiable, Hashable, Decodable {
    let id: String
    let title: String
    let episodeNumber: Int?
    let season: Int?
    let containerExtension: String
    let imageURL: URL?
    let plot: String?
    let duration: String?

    private enum CodingKeys: String, CodingKey {
        case id, title, season, info
        case episodeNum = "episode_num"
        case containerExtension = "container_extension"
    }

    private struct Info: Decodable {
        let movieImage: String?
        let plot: String?
        let duration: String?

        private enum CodingKeys: String, CodingKey {
            case movieImage = "movie_image"
            case plot, duration
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            movieImage = container.looseOptionalString(.movieImage)
            plot = container.looseOptionalString(.plot)
            duration = container.looseOptionalString(.duration)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.looseString(.id)

        let rawTitle = container.looseString(.title)
        let number = container.looseInt(.episodeNum)
        title = rawTitle.isEmpty ? "Episodio \(number ?? 0)" : rawTitle

        episodeNumber = number
        season = container.looseInt(.season)

        let rawExtension = container.looseString(.containerExtension)
        containerExtension = rawExtension.isEmpty ? "mp4" : rawExtension

        let details = try? container.decode(Info.self, forKey: .info)
        imageURL = details?.movieImage.flatMap { URL(string: $0) }
        plot = details?.plot
        duration = details?.duration
    }
}

struct SeasonGroup: Identifiable, Hashable {
    let id: Int
    let episodes: [Episode]
}

struct SeriesInfo: Decodable {
    let plot: String?
    let coverURL: URL?
    let seasons: [Int: [Episode]]

    private enum CodingKeys: String, CodingKey {
        case info, episodes
    }

    private struct Info: Decodable {
        let plot: String?
        let cover: String?

        private enum CodingKeys: String, CodingKey {
            case plot, cover
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            plot = container.looseOptionalString(.plot)
            cover = container.looseOptionalString(.cover)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let details = try? container.decode(Info.self, forKey: .info)
        plot = details?.plot
        coverURL = details?.cover.flatMap { URL(string: $0) }

        let raw = (try? container.decode([String: [Episode]].self, forKey: .episodes)) ?? [:]
        var grouped: [Int: [Episode]] = [:]
        for (key, episodes) in raw {
            let number = Int(key) ?? episodes.first?.season ?? 1
            grouped[number] = episodes.sorted {
                ($0.episodeNumber ?? 0) < ($1.episodeNumber ?? 0)
            }
        }
        seasons = grouped
    }

    var sortedSeasons: [SeasonGroup] {
        seasons.keys.sorted().map { SeasonGroup(id: $0, episodes: seasons[$0] ?? []) }
    }

    func nextEpisode(after episodeID: String) -> Episode? {
        let flat = sortedSeasons.flatMap { $0.episodes }
        guard let index = flat.firstIndex(where: { $0.id == episodeID }),
              flat.indices.contains(index + 1) else {
            return nil
        }
        return flat[index + 1]
    }
}

struct VodInfo: Decodable {
    let plot: String?
    let posterURL: URL?
    let duration: String?
    let genre: String?
    let cast: String?
    let director: String?
    let year: String?
    let containerExtension: String

    private enum CodingKeys: String, CodingKey {
        case info
        case movieData = "movie_data"
    }

    private struct Info: Decodable {
        let plot: String?
        let description: String?
        let movieImage: String?
        let duration: String?
        let genre: String?
        let cast: String?
        let director: String?
        let releasedate: String?

        private enum CodingKeys: String, CodingKey {
            case plot, description, duration, genre, cast, director, releasedate
            case movieImage = "movie_image"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            plot = container.looseOptionalString(.plot) ?? container.looseOptionalString(.description)
            description = container.looseOptionalString(.description)
            movieImage = container.looseOptionalString(.movieImage)
            duration = container.looseOptionalString(.duration)
            genre = container.looseOptionalString(.genre)
            cast = container.looseOptionalString(.cast)
            director = container.looseOptionalString(.director)
            releasedate = container.looseOptionalString(.releasedate)
        }
    }

    private struct MovieData: Decodable {
        let containerExtension: String

        private enum CodingKeys: String, CodingKey {
            case containerExtension = "container_extension"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let raw = container.looseString(.containerExtension)
            containerExtension = raw.isEmpty ? "mp4" : raw
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let details = try? container.decode(Info.self, forKey: .info)
        plot = details?.plot
        posterURL = details?.movieImage.flatMap { URL(string: $0) }
        duration = details?.duration
        genre = details?.genre
        cast = details?.cast
        director = details?.director
        year = details?.releasedate.map { String($0.prefix(4)) }

        let movie = try? container.decode(MovieData.self, forKey: .movieData)
        containerExtension = movie?.containerExtension ?? "mp4"
    }
}

struct EpgProgram: Decodable, Hashable {
    let title: String
    let description: String?
    let start: String?
    let end: String?
}

struct EpgListing: Decodable {
    let listings: [EpgProgram]

    private enum CodingKeys: String, CodingKey {
        case listings = "epg_listings"
    }

    private struct Raw: Decodable {
        let title: String?
        let description: String?
        let start: String?
        let end: String?

        private enum CodingKeys: String, CodingKey {
            case title, description, start, end
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            title = container.looseOptionalString(.title)
            description = container.looseOptionalString(.description)
            start = container.looseOptionalString(.start)
            end = container.looseOptionalString(.end)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let raw = (try? container.decode([Raw].self, forKey: .listings)) ?? []
        listings = raw.compactMap { item in
            guard let title = item.title, !title.isEmpty else { return nil }
            return EpgProgram(title: title, description: item.description, start: item.start, end: item.end)
        }
    }
}

// MARK: - ReproducciÃ³n

struct PlaybackItem: Identifiable, Hashable {
    let id: String
    let url: URL
    let title: String
    let subtitle: String?
    let posterURL: URL?
    let kind: MediaKind
    let streamID: String
    let episodeID: String?
    let seriesID: String?
    let containerExtension: String
    let isLive: Bool
    var startPosition: Double

    init(
        url: URL,
        title: String,
        subtitle: String? = nil,
        posterURL: URL? = nil,
        kind: MediaKind,
        streamID: String,
        episodeID: String? = nil,
        seriesID: String? = nil,
        containerExtension: String = "mp4",
        isLive: Bool = false,
        startPosition: Double = 0
    ) {
        self.url = url
        self.title = title
        self.subtitle = subtitle
        self.posterURL = posterURL
        self.kind = kind
        self.streamID = streamID
        self.episodeID = episodeID
        self.seriesID = seriesID
        self.containerExtension = containerExtension
        self.isLive = isLive
        self.startPosition = startPosition
        self.id = "\(kind.rawValue)-\(streamID)-\(episodeID ?? "main")"
    }
}

// MARK: - NavegaciÃ³n

enum Route: Hashable {
    case movie(VodStream)
    case series(Series)
    case live(LiveStream)
    case search
}
