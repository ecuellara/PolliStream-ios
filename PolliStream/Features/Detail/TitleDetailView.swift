import SwiftUI

struct TitleDetailView: View {
    enum Kind {
        case movie(VodStream)
        case series(Series)
    }

    let kind: Kind

    @Environment(\.theme) private var theme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(CatalogStore.self) private var catalog
    @Environment(LibraryStore.self) private var library
    @Environment(SettingsStore.self) private var settings
    @Environment(PlaybackPresenter.self) private var playback

    @State private var movieInfo: VodInfo?
    @State private var seriesInfo: SeriesInfo?
    @State private var selectedSeason: Int?
    @State private var isLoadingInfo = false
    @State private var infoError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                actionRow

                if let plot = plotText, !plot.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Sinopsis")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(theme.textSecondary)
                        Text(plot)
                            .font(.callout)
                            .foregroundStyle(theme.text.opacity(0.9))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if case .series = kind {
                    episodesSection
                }

                if let infoError {
                    Text(infoError)
                        .font(.caption)
                        .foregroundStyle(theme.danger)
                }

                Text("Fuente: \(catalog.credentials.server)")
                    .font(.caption2)
                    .foregroundStyle(theme.textSecondary.opacity(0.7))
            }
            .padding(20)
            .frame(maxWidth: sizeClass == .compact ? .infinity : 860, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadInfo()
        }
    }

    // MARK: - Cabecera

    private var header: some View {
        HStack(alignment: .top, spacing: 16) {
            RemoteImage(url: posterURL)
                .frame(width: 128, height: 192)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(theme.stroke, lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(theme.text)
                    .lineLimit(3)

                HStack(spacing: 8) {
                    if let rating = ratingText {
                        RatingPill(text: rating)
                    }
                    if let year, !year.isEmpty {
                        Text(year)
                            .font(.caption)
                            .foregroundStyle(theme.textSecondary)
                    }
                }

                if let genres, !genres.isEmpty {
                    Text(genres)
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(2)
                }

                if let duration, !duration.isEmpty {
                    Text(duration)
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }

                if case .series = kind, let count = seriesInfo?.seasons.count, count > 0 {
                    Text("\(count) temporada\(count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }
            }

            Spacer(minLength: 0)
        }
    }

    private var actionRow: some View {
        HStack(spacing: 14) {
            Button {
                playPrimary()
            } label: {
                PrimaryButtonLabel(title: primaryActionTitle, icon: "play.fill")
            }
            .buttonStyle(.plain)
            .disabled(isLoadingInfo && seriesInfo == nil)

            Button {
                library.toggleFavorite(
                    kind: favoriteKind,
                    mediaID: mediaID,
                    title: title,
                    subtitle: year,
                    posterURL: posterURL
                )
            } label: {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(isFavorite ? theme.accent : theme.text)
                    .padding(12)
                    .background(theme.surfaceHigh, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFavorite ? "Quitar de favoritos" : "Añadir a favoritos")

            Spacer()
        }
    }

    // MARK: - Episodios

    @ViewBuilder
    private var episodesSection: some View {
        if let info = seriesInfo {
            VStack(alignment: .leading, spacing: 12) {
                if info.sortedSeasons.count > 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(info.sortedSeasons) { season in
                                Button {
                                    selectedSeason = season.id
                                } label: {
                                    Text("Temporada \(season.id)")
                                        .font(.system(size: 12, weight: .semibold))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .foregroundStyle(selectedSeason == season.id ? theme.onAccent : theme.text)
                                        .background(
                                            selectedSeason == season.id ? theme.accent : theme.surfaceHigh,
                                            in: Capsule()
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                Text("Episodios")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.textSecondary)

                ForEach(currentEpisodes) { episode in
                    Button {
                        play(episode: episode)
                    } label: {
                        HStack(spacing: 12) {
                            RemoteImage(url: episode.imageURL ?? posterURL)
                                .frame(width: 108, height: 61)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(episodeLabel(episode))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(theme.accent)
                                Text(episode.title)
                                    .font(.footnote)
                                    .foregroundStyle(theme.text)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                                if let duration = episode.duration, !duration.isEmpty {
                                    Text(duration)
                                        .font(.caption2)
                                        .foregroundStyle(theme.textSecondary)
                                }
                            }

                            Spacer(minLength: 0)

                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 24))
                                .foregroundStyle(theme.accent)
                        }
                        .padding(10)
                        .background(theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        } else if isLoadingInfo {
            ProgressView()
                .tint(theme.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
        } else {
            Text("No se pudieron cargar los episodios de esta serie.")
                .font(.footnote)
                .foregroundStyle(theme.textSecondary)
        }
    }

    // MARK: - Datos derivados

    private var title: String {
        switch kind {
        case .movie(let movie): return movie.name
        case .series(let series): return series.name
        }
    }

    private var mediaID: String {
        switch kind {
        case .movie(let movie): return movie.id
        case .series(let series): return series.id
        }
    }

    private var favoriteKind: MediaKind {
        switch kind {
        case .movie: return .movie
        case .series: return .series
        }
    }

    private var posterURL: URL? {
        switch kind {
        case .movie(let movie): return movie.posterURL
        case .series(let series): return series.coverURL
        }
    }

    private var year: String? {
        switch kind {
        case .movie(let movie): return movie.year
        case .series(let series): return series.year
        }
    }

    private var genres: String? {
        switch kind {
        case .movie(let movie):
            return movieInfo?.genre ?? movie.genre
        case .series(let series):
            return series.genre
        }
    }

    private var duration: String? {
        if case .movie = kind {
            return movieInfo?.duration
        }
        return nil
    }

    private var plotText: String? {
        switch kind {
        case .movie(let movie): return movieInfo?.plot ?? movie.plot
        case .series(let series): return seriesInfo?.plot ?? series.plot
        }
    }

    private var ratingText: String? {
        switch kind {
        case .movie(let movie): return movie.displayRating
        case .series(let series):
            return series.rating > 0 ? String(format: "%.1f", series.rating) : nil
        }
    }

    private var isFavorite: Bool {
        library.isFavorite(kind: favoriteKind, mediaID: mediaID)
    }

    private var primaryActionTitle: String {
        switch kind {
        case .movie:
            return "Reproducir"
        case .series:
            return currentEpisodes.isEmpty ? "Sin episodios" : "Reproducir T\(selectedSeason ?? 1)E1"
        }
    }

    private var currentEpisodes: [Episode] {
        guard let info = seriesInfo else { return [] }
        if let selectedSeason, let episodes = info.seasons[selectedSeason] {
            return episodes
        }
        return info.sortedSeasons.first?.episodes ?? []
    }

    private func episodeLabel(_ episode: Episode) -> String {
        if let number = episode.episodeNumber {
            return "Episodio \(number)"
        }
        return "Episodio"
    }

    // MARK: - Acciones

    @MainActor
    private func loadInfo() async {
        guard !isLoadingInfo else { return }
        isLoadingInfo = true
        infoError = nil
        defer { isLoadingInfo = false }

        switch kind {
        case .movie(let movie):
            if let info = try? await catalog.vodInfo(vodID: movie.id) {
                movieInfo = info
            }
        case .series(let series):
            do {
                let info = try await catalog.seriesInfo(seriesID: series.id)
                seriesInfo = info
                selectedSeason = info.sortedSeasons.first?.id
            } catch {
                infoError = error.localizedDescription
            }
        }
    }

    private func playPrimary() {
        switch kind {
        case .movie(let movie):
            guard let item = PlaybackFactory.movie(
                movie,
                credentials: catalog.credentials,
                quality: settings.preferredQuality
            ) else { return }
            var resumable = item
            resumable.startPosition = library.position(for: item)
            playback.play(resumable)

        case .series:
            guard let first = currentEpisodes.first else { return }
            play(episode: first)
        }
    }

    private func play(episode: Episode) {
        guard case .series(let series) = kind else { return }
        guard let item = PlaybackFactory.episode(
            episode,
            seriesID: series.id,
            seriesTitle: series.name,
            posterURL: series.coverURL,
            credentials: catalog.credentials,
            quality: settings.preferredQuality
        ) else { return }

        var resumable = item
        resumable.startPosition = library.position(for: item)
        playback.play(resumable)
    }
}
