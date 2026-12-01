import SwiftUI

struct HomeView: View {
    var onSeeAll: (AppSection) -> Void = { _ in }

    @Environment(\.theme) private var theme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(CatalogStore.self) private var catalog
    @Environment(LibraryStore.self) private var library
    @Environment(PlaybackPresenter.self) private var playback
    @Environment(SettingsStore.self) private var settings

    private var heroHeight: CGFloat { sizeClass == .compact ? 235 : 320 }
    private var posterWidth: CGFloat { sizeClass == .compact ? 116 : 150 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if catalog.home.isEmpty, catalog.isLoadingHome {
                    loadingState
                } else if let error = catalog.homeError, catalog.home.isEmpty {
                    MessageState(
                        icon: "wifi.exclamationmark",
                        title: "No se pudo cargar el catÃ¡logo",
                        message: error,
                        retryTitle: "Reintentar",
                        retry: { Task { await catalog.refreshHome() } }
                    )
                } else if catalog.home.isEmpty {
                    MessageState(
                        icon: "rectangle.stack.badge.play",
                        title: "TodavÃ­a no hay contenido",
                        message: "Este servidor no devolviÃ³ pelÃ­culas, series ni canales.",
                        retryTitle: "Actualizar",
                        retry: { Task { await catalog.refreshHome() } }
                    )
                } else {
                    heroRow
                    continueWatchingRow
                    moviesRow
                    seriesRow
                    liveRow
                }
            }
            .padding(.vertical, 10)
        }
        .refreshable {
            await catalog.refreshHome()
        }
        .background(theme.background.ignoresSafeArea())
        .navigationTitle(sizeClass == .compact ? "" : "Inicio")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if sizeClass == .compact {
                ToolbarItem(placement: .principal) {
                    BrandLockup(compact: true)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(value: Route.search) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(theme.text)
                    }
                    .accessibilityLabel("Buscar")
                }
            }
        }
        .task {
            await catalog.loadHome()
        }
    }

    // MARK: - Hero

    private var featured: [VodStream] {
        catalog.home.featured.isEmpty
            ? Array(catalog.home.movies.filter { $0.posterURL != nil }.prefix(8))
            : catalog.home.featured
    }

    private var heroRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(featured) { movie in
                    NavigationLink(value: Route.movie(movie)) {
                        HeroPosterCard(
                            title: movie.name,
                            subtitle: meta(for: movie),
                            posterURL: movie.posterURL,
                            height: heroHeight
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
        .scrollClipDisabled()
    }

    // MARK: - Continuar viendo

    @ViewBuilder
    private var continueWatchingRow: some View {
        let entries = library.continueWatching()
        if !entries.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Continuar viendo")
                    .padding(.horizontal, 20)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(entries) { entry in
                            WideCard(
                                title: entry.title,
                                subtitle: entry.timeLeftLabel,
                                imageURL: entry.posterURL.flatMap { URL(string: $0) },
                                progress: entry.progressFraction,
                                showsRemove: true,
                                onRemove: { library.removeProgress(id: entry.id) },
                                width: sizeClass == .compact ? 232 : 280,
                                isHighlighted: entry == entries.first
                            )
                            .onTapGesture {
                                if let item = resumeItem(for: entry) {
                                    playback.play(item)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .scrollClipDisabled()
            }
        }
    }

    // MARK: - Filas

    @ViewBuilder
    private var moviesRow: some View {
        if !catalog.home.movies.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "Recomendado para ti",
                    actionTitle: "Ver todo",
                    action: { onSeeAll(.movies) }
                )
                .padding(.horizontal, 20)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 14) {
                        ForEach(catalog.home.movies.prefix(20)) { movie in
                            NavigationLink(value: Route.movie(movie)) {
                                WideCard(
                                    title: movie.name,
                                    subtitle: meta(for: movie),
                                    imageURL: movie.posterURL,
                                    width: sizeClass == .compact ? 232 : 280
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .scrollClipDisabled()
            }
        }
    }

    @ViewBuilder
    private var seriesRow: some View {
        if !catalog.home.series.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "Series",
                    actionTitle: "Ver todo",
                    action: { onSeeAll(.series) }
                )
                .padding(.horizontal, 20)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 14) {
                        ForEach(catalog.home.series.prefix(20)) { series in
                            NavigationLink(value: Route.series(series)) {
                                PosterCard(
                                    title: series.name,
                                    posterURL: series.coverURL,
                                    subtitle: series.year,
                                    badge: series.rating > 0 ? String(format: "%.1f", series.rating) : nil,
                                    width: posterWidth
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .scrollClipDisabled()
            }
        }
    }

    @ViewBuilder
    private var liveRow: some View {
        if !catalog.home.live.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "En vivo ahora",
                    actionTitle: "Ver todo",
                    action: { onSeeAll(.live) }
                )
                .padding(.horizontal, 20)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 14) {
                        ForEach(catalog.home.live.prefix(20)) { channel in
                            NavigationLink(value: Route.live(channel)) {
                                ChannelTile(channel: channel, width: sizeClass == .compact ? 104 : 124)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .scrollClipDisabled()
            }
        }
    }

    private var loadingState: some View {
        VStack(alignment: .leading, spacing: 24) {
            SkeletonRow(cardWidth: heroHeight * 0.67, cardHeight: heroHeight, count: 3)
                .padding(.horizontal, 20)
            SkeletonRow(cardWidth: 232, cardHeight: 130, count: 3)
                .padding(.horizontal, 20)
            SkeletonRow(cardWidth: posterWidth, cardHeight: posterWidth * 1.5, count: 5)
                .padding(.horizontal, 20)
        }
        .padding(.top, 8)
    }

    // MARK: - Utilidades

    private func meta(for movie: VodStream) -> String? {
        var parts: [String] = []
        if let year = movie.year, !year.isEmpty { parts.append(year) }
        if let genre = movie.genre, !genre.isEmpty { parts.append(genre) }
        return parts.isEmpty ? nil : parts.joined(separator: " Â· ")
    }

    private func resumeItem(for entry: WatchEntry) -> PlaybackItem? {
        switch entry.kind {
        case .movie:
            guard let url = StreamURLBuilder.movie(
                catalog.credentials,
                streamID: entry.streamID,
                containerExtension: entry.containerExtension,
                quality: settings.preferredQuality
            ) else { return nil }

            return PlaybackItem(
                url: url,
                title: entry.title,
                subtitle: entry.subtitle,
                posterURL: entry.posterURL.flatMap { URL(string: $0) },
                kind: .movie,
                streamID: entry.streamID,
                containerExtension: entry.containerExtension,
                startPosition: entry.position
            )

        case .series:
            guard let url = StreamURLBuilder.episode(
                catalog.credentials,
                episodeID: entry.streamID,
                containerExtension: entry.containerExtension,
                quality: settings.preferredQuality
            ) else { return nil }

            return PlaybackItem(
                url: url,
                title: entry.title,
                subtitle: entry.subtitle,
                posterURL: entry.posterURL.flatMap { URL(string: $0) },
                kind: .series,
                streamID: entry.streamID,
                episodeID: entry.episodeID ?? entry.streamID,
                seriesID: entry.seriesID,
                containerExtension: entry.containerExtension,
                startPosition: entry.position
            )

        case .live:
            return nil
        }
    }
}
