import Foundation

/// Convierte modelos del catálogo en algo reproducible.
enum PlaybackFactory {
    static func live(
        _ channel: LiveStream,
        credentials: XtreamCredentials,
        format: LiveStreamFormat
    ) -> PlaybackItem? {
        guard let url = StreamURLBuilder.live(credentials, streamID: channel.id, format: format) else {
            return nil
        }
        return PlaybackItem(
            url: url,
            title: channel.name,
            subtitle: "En vivo",
            posterURL: channel.iconURL,
            kind: .live,
            streamID: channel.id,
            isLive: true
        )
    }

    static func movie(
        _ movie: VodStream,
        credentials: XtreamCredentials,
        quality: VideoQuality
    ) -> PlaybackItem? {
        guard let url = StreamURLBuilder.movie(
            credentials,
            streamID: movie.id,
            containerExtension: movie.containerExtension,
            quality: quality
        ) else { return nil }

        return PlaybackItem(
            url: url,
            title: movie.name,
            subtitle: meta(for: movie),
            posterURL: movie.posterURL,
            kind: .movie,
            streamID: movie.id,
            containerExtension: movie.containerExtension
        )
    }

    static func episode(
        _ episode: Episode,
        seriesID: String,
        seriesTitle: String,
        posterURL: URL?,
        credentials: XtreamCredentials,
        quality: VideoQuality
    ) -> PlaybackItem? {
        guard let url = StreamURLBuilder.episode(
            credentials,
            episodeID: episode.id,
            containerExtension: episode.containerExtension,
            quality: quality
        ) else { return nil }

        let prefix: String
        if let season = episode.season, let number = episode.episodeNumber {
            prefix = "T\(season)E\(number) · "
        } else if let number = episode.episodeNumber {
            prefix = "Ep. \(number) · "
        } else {
            prefix = ""
        }

        return PlaybackItem(
            url: url,
            title: "\(prefix)\(episode.title)",
            subtitle: seriesTitle,
            posterURL: episode.imageURL ?? posterURL,
            kind: .series,
            streamID: episode.id,
            episodeID: episode.id,
            seriesID: seriesID,
            containerExtension: episode.containerExtension
        )
    }

    private static func meta(for movie: VodStream) -> String? {
        var parts: [String] = []
        if let year = movie.year, !year.isEmpty { parts.append(year) }
        if let genre = movie.genre, !genre.isEmpty { parts.append(genre) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
