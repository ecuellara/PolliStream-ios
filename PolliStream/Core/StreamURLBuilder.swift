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

/// Decide qué motor reproduce una URL.
///
/// Estrategia (la misma que usan los reproductores IPTV del mercado):
///
/// 1. **AVPlayer primero** para todo lo que pueda intentar, incluido MPEG-TS:
///    AVFoundation demuxa `.ts` por HTTP en la mayoría de paneles y da PiP,
///    AirPlay y recuperación nativa.
/// 2. **VLCKit solo como respaldo** cuando AVPlayer falla, o cuando el
///    contenedor es de los que AVPlayer no abre (MKV, AVI, WebM, FLV).
/// 3. VLCKit se compila **solo si el pod está instalado**: `#if canImport`
///    aquí y en `VLCPlayerView`. Sin pod, el router nunca devuelve `.vlc`.
enum PlaybackRouter {
    enum Engine: Equatable {
        case avPlayer
        case vlc
    }

    /// Contenedores que AVFoundation no demuxa de forma fiable.
    static let vlcOnlyExtensions: Set<String> = [
        "mkv", "avi", "webm", "flv", "wmv", "divx", "m2ts", "mts", "ogv"
    ]

    /// `true` si la compilación incluye `MobileVLCKit` (pod instalado).
    static var isVLCKitAvailable: Bool {
        #if canImport(MobileVLCKit)
        return true
        #else
        return false
        #endif
    }

    /// Motor preferido. Optimista: AVPlayer salvo contenedor que no soporta.
    static func engine(for url: URL) -> Engine {
        guard vlcOnlyExtensions.contains(fileExtension(of: url)) else {
            return .avPlayer
        }
        return isVLCKitAvailable ? .vlc : .avPlayer
    }

    /// Alternativa a probar cuando el motor actual falla.
    ///
    /// `nil` si no hay otra: o no se compiló VLCKit, o ya estamos en VLC y no
    /// queda motor al que caer.
    static func fallbackEngine(for url: URL) -> Engine? {
        guard isVLCKitAvailable else { return nil }
        guard engine(for: url) == .avPlayer else { return nil }
        return .vlc
    }

    /// Extensión en minúsculas, sin depender de que la URL tenga la ruta limpia.
    static func fileExtension(of url: URL) -> String {
        var ext = url.pathExtension.lowercased()
        if ext.isEmpty, let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let last = components.path.split(separator: "/").last {
            ext = (last as NSString).pathExtension.lowercased()
        }
        return ext
    }
}
