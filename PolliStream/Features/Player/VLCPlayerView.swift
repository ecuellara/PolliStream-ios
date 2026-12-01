#if canImport(MobileVLCKit)
import MobileVLCKit
import SwiftUI
import UIKit

/// Reproductor VLC. Es el respaldo cuando AVPlayer falla, y el motor principal
/// para MKV/AVI/WebM/FLV. Solo se compila si el pod `MobileVLCKit` está
/// instalado (`#if canImport`).
struct VLCPlayerView: UIViewRepresentable {
    let url: URL
    /// Segundos desde los que reanudar (continuar viendo).
    var startPosition: Double = 0
    /// Posición en segundos, informada cada 5 s para guardar el progreso.
    var onProgress: ((Double) -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(startPosition: startPosition, onProgress: onProgress)
    }

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .black

        let player = VLCMediaPlayer()
        player.media = VLCMedia(url: url)
        player.drawable = container

        context.coordinator.player = player
        player.play()
        context.coordinator.seekIfNeeded()
        context.coordinator.startReporting()

        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.stop()
        coordinator.player?.stop()
        coordinator.player?.drawable = nil
        coordinator.player = nil
    }

    final class Coordinator {
        var player: VLCMediaPlayer?

        private let startPosition: Double
        private let onProgress: ((Double) -> Void)?
        private var timer: Timer?
        private var lastReported: Double = 0

        init(startPosition: Double, onProgress: ((Double) -> Void)?) {
            self.startPosition = startPosition
            self.onProgress = onProgress
        }

        func seekIfNeeded() {
            guard startPosition > 1 else { return }
            player?.time = VLCTime(int: Int32(startPosition * 1000))
        }

        func startReporting() {
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
                guard let self, let time = self.player?.time else { return }
                let seconds = Double(time.intValue) / 1000
                guard seconds > 1, abs(seconds - self.lastReported) >= 5 else { return }
                self.lastReported = seconds
                self.onProgress?(seconds)
            }
        }

        func stop() {
            timer?.invalidate()
            timer = nil
        }
    }
}
#endif
