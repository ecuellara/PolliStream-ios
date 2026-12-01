import AVFoundation
import AVKit
import Combine
import SwiftUI
import UIKit

struct PlayerScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(LibraryStore.self) private var library
    @Environment(SettingsStore.self) private var settings
    @Environment(CatalogStore.self) private var catalog

    @State private var currentItem: PlaybackItem
    @State private var reloadToken = UUID()
    @State private var engine: PlaybackRouter.Engine
    @State private var failureMessage: String?
    @State private var nextItem: PlaybackItem?
    @State private var showNext = false
    /// Última posición conocida, para reanudar al cambiar de motor.
    @State private var lastPosition: Double = 0
    /// Evita un bucle AVPlayer → VLC → AVPlayer en el mismo contenido.
    @State private var didAutoFallback = false

    init(item: PlaybackItem) {
        _currentItem = State(initialValue: item)
        _engine = State(initialValue: PlaybackRouter.engine(for: item.url))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            playerContent
            topBar
            if showNext, let nextItem {
                nextOverlay(nextItem)
            }
            if let failureMessage {
                failureOverlay(failureMessage)
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .task {
            await prepareNextEpisode()
        }
    }

    // MARK: - Reproductor

    @ViewBuilder
    private var playerContent: some View {
        if engine == .vlc {
            vlcContent
        } else {
            AVPlayerContainer(
                url: currentItem.url,
                startPosition: currentItem.startPosition,
                isLive: currentItem.isLive,
                onProgress: { position, duration in
                    lastPosition = position
                    library.updateProgress(item: currentItem, position: position, duration: duration)
                },
                onEnded: handleEnded,
                onFailure: handleAVFailure
            )
            .id(reloadToken)
            .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var vlcContent: some View {
        #if canImport(MobileVLCKit)
        VLCPlayerView(
            url: currentItem.url,
            startPosition: currentItem.startPosition,
            onProgress: { position in
                lastPosition = position
                library.updateProgress(
                    item: currentItem,
                    position: position,
                    duration: 0
                )
            }
        )
        .id(reloadToken)
        .ignoresSafeArea()
        #else
        unsupportedContent(
            "Esta compilación no incluye VLCKit, así que no puede abrir este contenedor.\n\nPuedes verlo en la app VLC del dispositivo."
        )
        #endif
    }

    private func unsupportedContent(_ message: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "play.slash.fill")
                .font(.system(size: 34))
                .foregroundStyle(theme.textSecondary)

            Text("Formato no soportado por el reproductor del sistema")
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)

            Text(message)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.7))
                .padding(.horizontal, 28)

            HStack(spacing: 12) {
                Button("Abrir en VLC") { openInVLC() }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.accent)

                Button("Cerrar") { dismiss() }
                    .buttonStyle(.bordered)
                    .tint(.white)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.85))
    }

    // MARK: - Controles

    private var topBar: some View {
        VStack {
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(.black.opacity(0.45), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Cerrar reproductor")

                VStack(alignment: .leading, spacing: 1) {
                    Text(currentItem.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if let subtitle = currentItem.subtitle {
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.65))
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                Menu {
                    Button("Reintentar") {
                        failureMessage = nil
                        didAutoFallback = false
                        reloadToken = UUID()
                    }
                    Button("Abrir en VLC") { openInVLC() }

                    if PlaybackRouter.isVLCKitAvailable {
                        if engine == .vlc {
                            Button("Reproducir con AVPlayer") { switchEngine(to: .avPlayer) }
                        } else {
                            Button("Reproducir con VLC") { switchEngine(to: .vlc) }
                        }
                    }

                    if currentItem.isLive {
                        Button("Probar MPEG-TS (.ts)") { switchLiveFormat(.ts) }
                        Button("Probar HLS (.m3u8)") { switchLiveFormat(.hls) }
                    }

                    if !currentItem.isLive {
                        Button("Reiniciar desde el principio") {
                            currentItem.startPosition = 0
                            lastPosition = 0
                            didAutoFallback = false
                            reloadToken = UUID()
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(.black.opacity(0.45), in: Circle())
                }
                .accessibilityLabel("Opciones de reproducción")
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)

            Spacer()
        }
    }

    private func nextOverlay(_ next: PlaybackItem) -> some View {
        VStack(spacing: 12) {
            Text("Siguiente episodio")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))

            Text(next.title)
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)

            HStack(spacing: 12) {
                Button("Reproducir") { play(next) }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.accent)

                Button("Ahora no") { showNext = false }
                    .buttonStyle(.bordered)
                    .tint(.white)
            }
        }
        .padding(24)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(32)
    }

    private func failureOverlay(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 28))
                .foregroundStyle(theme.danger)

            Text("No se pudo reproducir")
                .font(.headline)
                .foregroundStyle(.white)

            Text(message)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.7))

            if PlaybackRouter.fallbackEngine(for: currentItem.url) == nil,
               !PlaybackRouter.isVLCKitAvailable,
               PlaybackRouter.vlcOnlyExtensions.contains(PlaybackRouter.fileExtension(of: currentItem.url)) {
                Text("Este formato necesita VLCKit, que no va incluido en esta compilación.")
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.danger.opacity(0.9))
            }

            HStack(spacing: 10) {
                Button("Reintentar") {
                    failureMessage = nil
                    didAutoFallback = false
                    reloadToken = UUID()
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)

                Button("Abrir en VLC") { openInVLC() }
                    .buttonStyle(.bordered)
                    .tint(.white)
            }
        }
        .padding(22)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(28)
    }

    // MARK: - Acciones

    private func play(_ item: PlaybackItem) {
        currentItem = item
        engine = PlaybackRouter.engine(for: item.url)
        lastPosition = 0
        didAutoFallback = false
        showNext = false
        failureMessage = nil
        reloadToken = UUID()
        Task { await prepareNextEpisode() }
    }

    /// AVPlayer no pudo: si hay VLCKit, cambia de motor conservando la posición.
    private func handleAVFailure(_ message: String) {
        if !didAutoFallback, let fallback = PlaybackRouter.fallbackEngine(for: currentItem.url) {
            didAutoFallback = true
            if lastPosition > 1, !currentItem.isLive {
                currentItem.startPosition = lastPosition
            }
            engine = fallback
            failureMessage = nil
            reloadToken = UUID()
            return
        }
        failureMessage = message
    }

    private func switchEngine(to newEngine: PlaybackRouter.Engine) {
        if lastPosition > 1, !currentItem.isLive {
            currentItem.startPosition = lastPosition
        }
        didAutoFallback = true
        engine = newEngine
        failureMessage = nil
        reloadToken = UUID()
    }

    private func handleEnded() {
        library.markFinished(item: currentItem)
        if settings.autoplayNext, let nextItem {
            play(nextItem)
        } else if nextItem != nil {
            showNext = true
        }
    }

    @MainActor
    private func prepareNextEpisode() async {
        guard currentItem.kind == .series,
              let seriesID = currentItem.seriesID,
              let episodeID = currentItem.episodeID,
              let seriesTitle = currentItem.subtitle else {
            nextItem = nil
            return
        }

        guard let info = try? await catalog.seriesInfo(seriesID: seriesID) else { return }
        guard let episode = info.nextEpisode(after: episodeID) else {
            nextItem = nil
            return
        }

        nextItem = PlaybackFactory.episode(
            episode,
            seriesID: seriesID,
            seriesTitle: seriesTitle,
            posterURL: currentItem.posterURL,
            credentials: catalog.credentials,
            quality: settings.preferredQuality
        )
    }

    private func switchLiveFormat(_ format: LiveStreamFormat) {
        guard let url = StreamURLBuilder.live(
            catalog.credentials,
            streamID: currentItem.streamID,
            format: format
        ) else { return }

        currentItem = PlaybackItem(
            url: url,
            title: currentItem.title,
            subtitle: currentItem.subtitle,
            posterURL: currentItem.posterURL,
            kind: .live,
            streamID: currentItem.streamID,
            isLive: true
        )
        engine = PlaybackRouter.engine(for: url)
        lastPosition = 0
        didAutoFallback = false
        failureMessage = nil
        reloadToken = UUID()
    }

    private func openInVLC() {
        var components = URLComponents()
        components.scheme = "vlc-x-callback"
        components.host = "x-callback-url"
        components.path = "/stream"
        components.queryItems = [URLQueryItem(name: "url", value: currentItem.url.absoluteString)]

        if let url = components.url {
            UIApplication.shared.open(url)
        } else {
            UIApplication.shared.open(currentItem.url)
        }
    }
}

// MARK: - AVPlayer

private struct AVPlayerContainer: View {
    let url: URL
    let startPosition: Double
    let isLive: Bool
    let onProgress: (Double, Double) -> Void
    let onEnded: () -> Void
    let onFailure: (String) -> Void

    @State private var player = AVPlayer()
    @State private var timeObserver: Any?
    @State private var started = false
    @State private var lastReported: Double = 0
    @State private var reportedFailure = false

    var body: some View {
        VideoPlayer(player: player)
            .onAppear(perform: start)
            .onDisappear(perform: stop)
            .onReceive(NotificationCenter.default.publisher(for: AVPlayerItem.didPlayToEndTimeNotification)) { _ in
                onEnded()
            }
    }

    private func start() {
        guard !started else { return }
        started = true
        AudioSessionManager.activate()

        player.replaceCurrentItem(with: AVPlayerItem(url: url))
        player.preventsDisplaySleepDuringVideoPlayback = true

        if startPosition > 1, !isLive {
            player.seek(
                to: CMTime(seconds: startPosition, preferredTimescale: 600),
                toleranceBefore: .zero,
                toleranceAfter: .zero
            )
        }
        player.play()

        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 1, preferredTimescale: 600),
            queue: .main
        ) { time in
            guard let current = player.currentItem else { return }

            if current.status == .failed, !reportedFailure {
                reportedFailure = true
                onFailure(current.error?.localizedDescription ?? "Error de reproducción.")
                return
            }

            let position = time.seconds
            guard position.isFinite else { return }
            if position - lastReported >= 5 {
                lastReported = position
                let duration = current.duration.seconds
                onProgress(position, duration.isFinite ? duration : 0)
            }
        }
    }

    private func stop() {
        if let timeObserver {
            player.removeTimeObserver(timeObserver)
        }
        timeObserver = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
    }
}

// MARK: - Audio

enum AudioSessionManager {
    static func activate() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay])
        try? session.setActive(true)
    }
}
