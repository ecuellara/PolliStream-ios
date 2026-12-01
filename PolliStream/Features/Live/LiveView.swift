import SwiftUI

struct LiveView: View {
    @Environment(\.theme) private var theme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(CatalogStore.self) private var catalog
    @Environment(SettingsStore.self) private var settings
    @Environment(PlaybackPresenter.self) private var playback

    @State private var selection: String?
    @State private var channels: [LiveStream] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var query = ""

    private var visibleCategories: [Category] {
        catalog.visibleCategories(catalog.liveCategories, hideAdult: settings.hideAdult)
    }

    private var tileWidth: CGFloat { sizeClass == .compact ? 104 : 128 }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: tileWidth), spacing: 14, alignment: .top)]
    }

    private var filtered: [LiveStream] {
        guard !query.isEmpty else { return channels }
        return channels.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CategoryChips(categories: visibleCategories, selection: $selection, allowsAll: false)
                    .padding(.horizontal, 20)

                content
            }
            .padding(.top, 8)
        }
        .background(theme.background.ignoresSafeArea())
        .navigationTitle("En vivo")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $query, prompt: "Buscar canal en esta categoría")
        .task {
            await catalog.loadTaxonomy()
            if selection == nil {
                selection = visibleCategories.first?.id
            }
        }
        .task(id: selection) {
            await loadChannels()
        }
    }

    @ViewBuilder
    private var content: some View {
        if selection == nil || (isLoading && channels.isEmpty) {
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
                retry: { Task { await loadChannels(force: true) } }
            )
        } else if filtered.isEmpty {
            MessageState(
                icon: query.isEmpty ? "tv.slash" : "magnifyingglass",
                title: query.isEmpty ? "Sin canales" : "Ningún canal coincide",
                message: query.isEmpty ? "Esta categoría no tiene canales." : "Prueba con otra palabra."
            )
        } else {
            LazyVGrid(columns: columns, alignment: .leading, spacing: 18) {
                ForEach(filtered) { channel in
                    NavigationLink(value: Route.live(channel)) {
                        ChannelTile(channel: channel, width: tileWidth)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
    }

    @MainActor
    private func loadChannels(force: Bool = false) async {
        guard let categoryID = selection, !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            if force || channels.isEmpty {
                channels = try await catalog.loadLive(categoryID: categoryID)
            }
        } catch {
            errorMessage = error.localizedDescription
            channels = []
        }
    }
}

struct LiveChannelDetailView: View {
    let channel: LiveStream

    @Environment(\.theme) private var theme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(CatalogStore.self) private var catalog
    @Environment(LibraryStore.self) private var library
    @Environment(SettingsStore.self) private var settings
    @Environment(PlaybackPresenter.self) private var playback

    @State private var epg: [EpgProgram] = []
    @State private var didLoadEpg = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top, spacing: 16) {
                    RemoteImage(url: channel.iconURL, fit: true)
                        .frame(width: 120, height: 80)
                        .background(theme.surfaceHigh)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 6) {
                        Text(channel.name)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(theme.text)
                            .lineLimit(3)

                        Text("En directo")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.accent)
                    }

                    Spacer(minLength: 0)
                }

                HStack(spacing: 12) {
                    Button {
                        playChannel()
                    } label: {
                        PrimaryButtonLabel(title: "Ver ahora", icon: "play.fill")
                    }
                    .buttonStyle(.plain)

                    Button {
                        library.toggleFavorite(
                            kind: .live,
                            mediaID: channel.id,
                            title: channel.name,
                            subtitle: "En vivo",
                            posterURL: channel.iconURL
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
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Programación")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(theme.textSecondary)

                    if epg.isEmpty {
                        Text(didLoadEpg
                             ? "Este canal no publica guía de programación."
                             : "Cargando programación…")
                            .font(.footnote)
                            .foregroundStyle(theme.textSecondary)
                    } else {
                        ForEach(epg.indices, id: \.self) { index in
                            let program = epg[index]
                            VStack(alignment: .leading, spacing: 3) {
                                Text(program.title)
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(theme.text)
                                if let start = program.start, let end = program.end {
                                    Text("\(start) – \(end)")
                                        .font(.caption2)
                                        .foregroundStyle(theme.textSecondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .cardStyle(theme, padding: 12)
                        }
                    }
                }

                Text("Servidor: \(catalog.credentials.server)")
                    .font(.caption2)
                    .foregroundStyle(theme.textSecondary.opacity(0.8))
            }
            .padding(20)
            .frame(maxWidth: sizeClass == .compact ? .infinity : 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background.ignoresSafeArea())
        .navigationTitle("Canal")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard !didLoadEpg else { return }
            didLoadEpg = true
            epg = await catalog.shortEpg(streamID: channel.id)
        }
    }

    private var isFavorite: Bool {
        library.isFavorite(kind: .live, mediaID: channel.id)
    }

    private func playChannel() {
        guard let item = PlaybackFactory.live(
            channel,
            credentials: catalog.credentials,
            format: settings.liveFormat
        ) else { return }
        playback.play(item)
    }
}
