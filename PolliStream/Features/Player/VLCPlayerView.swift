#if canImport(MobileVLCKit)
import MobileVLCKit
import SwiftUI
import UIKit

/// Reproductor VLC para MPEG-TS, MKV, AVI y demás formatos que AVPlayer no
/// soporta. Solo se compila si el pod `MobileVLCKit` está instalado.
struct VLCPlayerView: UIViewRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .black

        let player = VLCMediaPlayer()
        player.media = VLCMedia(url: url)
        player.drawable = container

        context.coordinator.player = player
        player.play()

        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.player?.stop()
        coordinator.player?.drawable = nil
        coordinator.player = nil
    }

    final class Coordinator {
        var player: VLCMediaPlayer?
    }
}
#endif
