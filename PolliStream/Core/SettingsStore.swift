import Foundation
import Observation

/// Preferencias no secretas. Las credenciales viven en Keychain.
///
/// Se usan setters explícitos en lugar de `didSet` para no depender del
/// comportamiento del macro `@Observable` con observadores de propiedad.
@MainActor
@Observable
final class SettingsStore {
    private(set) var palette: ThemePalette
    private(set) var liveFormat: LiveStreamFormat
    private(set) var preferredQuality: VideoQuality
    private(set) var hideAdult: Bool
    private(set) var autoplayNext: Bool

    private let defaults: UserDefaults
    private enum Key {
        static let palette = "pollistream.settings.palette"
        static let liveFormat = "pollistream.settings.liveFormat"
        static let quality = "pollistream.settings.quality"
        static let hideAdult = "pollistream.settings.hideAdult"
        static let autoplayNext = "pollistream.settings.autoplayNext"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        palette = ThemePalette(rawValue: defaults.string(forKey: Key.palette) ?? "") ?? .stream
        liveFormat = LiveStreamFormat(rawValue: defaults.string(forKey: Key.liveFormat) ?? "") ?? .auto
        preferredQuality = VideoQuality(rawValue: defaults.string(forKey: Key.quality) ?? "") ?? .auto

        if defaults.object(forKey: Key.hideAdult) == nil {
            hideAdult = true
        } else {
            hideAdult = defaults.bool(forKey: Key.hideAdult)
        }

        if defaults.object(forKey: Key.autoplayNext) == nil {
            autoplayNext = true
        } else {
            autoplayNext = defaults.bool(forKey: Key.autoplayNext)
        }
    }

    func setPalette(_ value: ThemePalette) {
        palette = value
        defaults.set(value.rawValue, forKey: Key.palette)
    }

    func setLiveFormat(_ value: LiveStreamFormat) {
        liveFormat = value
        defaults.set(value.rawValue, forKey: Key.liveFormat)
    }

    func setQuality(_ value: VideoQuality) {
        preferredQuality = value
        defaults.set(value.rawValue, forKey: Key.quality)
    }

    func setHideAdult(_ value: Bool) {
        hideAdult = value
        defaults.set(value, forKey: Key.hideAdult)
    }

    func setAutoplayNext(_ value: Bool) {
        autoplayNext = value
        defaults.set(value, forKey: Key.autoplayNext)
    }
}
