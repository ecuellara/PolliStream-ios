import Foundation

/// Construye las URLs de reproducción del panel.
///
/// {server}/live/{user}/{pass}/{streamID}.m3u8
/// {server}/live/{user}/{pass}/{streamID}.ts
/// {server}/movie/{user}/{pass}/{streamID}.{ext}
/// {server}/series/{user}/{pass}/{episodeID}.{ext}
enum StreamURLBuilder {
    static func live(
        _ credentials: XtreamCredentials,
        streamID: String,
        format: LiveStreamFormat = .auto
    ) -> URL? {
        build(
            credentials,
            section: "live",
            id: streamID,
            fileExtension: format.fileExtension
        )
    }

    static func movie(
        _ credentials: XtreamCredentials,
        streamID: String,
        containerExtension: String,
        quality: VideoQuality = .auto
    ) -> URL? {
        build(
            credentials,
            section: "movie",
            id: streamID,
            fileExtension: sanitize(containerExtension, fallback: "mp4"),
            quality: quality
        )
    }

    static func episode(
        _ credentials: XtreamCredentials,
        episodeID: String,
        containerExtension: String,
        quality: VideoQuality = .auto
    ) -> URL? {
        build(
            credentials,
            section: "series",
            id: episodeID,
            fileExtension: sanitize(containerExtension, fallback: "mp4"),
            quality: quality
        )
    }

    // MARK: - Interno

    private static func build(
        _ credentials: XtreamCredentials,
        section: String,
        id: String,
        fileExtension: String,
        quality: VideoQuality = .auto
    ) -> URL? {
        guard let base = credentials.baseURL else { return nil }

        var url = base
            .appendingPathComponent(section)
            .appendingPathComponent(credentials.username)
            .appendingPathComponent(credentials.password)
            .appendingPathComponent("\(id).\(fileExtension)")

        if let query = quality.queryParam {
            var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            components?.queryItems = [URLQueryItem(name: "q", value: query)]
            url = components?.url ?? url
        }
        return url
    }

    private static func sanitize(_ raw: String, fallback: String) -> String {
        let cleaned = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "./"))
            .lowercased()
        let allowed = CharacterSet.alphanumerics
        guard !cleaned.isEmpty,
              cleaned.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return fallback
        }
        return cleaned
    }
}

/// Decide qué motor puede reproducir una URL.
///
/// AVPlayer cubre HLS y MP4/MOV; MPEG-TS y contenedores como MKV/AVI necesitan
/// VLCKit (`#if canImport(MobileVLCKit)` en el reproductor).
enum PlaybackRouter {
    enum Engine: Equatable {
        case avPlayer
        case vlc
        case unsupported(String)
    }

    static func engine(for url: URL) -> Engine {
        let path = url.path.lowercased()
        switch true {
        case path.hasSuffix(".m3u8"):
            return .avPlayer
        case path.hasSuffix(".mp4"), path.hasSuffix(".m4v"), path.hasSuffix(".mov"):
            return .avPlayer
        case path.hasSuffix(".ts"), path.hasSuffix(".mkv"), path.hasSuffix(".avi"),
             path.hasSuffix(".webm"), path.hasSuffix(".flv"):
            return .vlc
        default:
            return .avPlayer
        }
    }
}
