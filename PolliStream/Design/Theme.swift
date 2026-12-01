import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}

struct Theme: Equatable {
    var background: Color
    var surface: Color
    var surfaceHigh: Color
    var accent: Color
    var onAccent: Color
    var text: Color
    var textSecondary: Color
    var stroke: Color
    var danger: Color

    static func make(_ palette: ThemePalette) -> Theme {
        switch palette {
        case .stream:
            return Theme(
                background: Color(hex: 0x080B12),
                surface: Color(hex: 0x111725),
                surfaceHigh: Color(hex: 0x1B2333),
                accent: Color(hex: 0xA7E8DA),
                onAccent: Color(hex: 0x062019),
                text: Color(hex: 0xF4F7F9),
                textSecondary: Color(hex: 0x93A0B4),
                stroke: Color(hex: 0x1F2A3B),
                danger: Color(hex: 0xFF8A80)
            )
        case .red:
            return Theme(
                background: Color(hex: 0x121414),
                surface: Color(hex: 0x1E2020),
                surfaceHigh: Color(hex: 0x282A2B),
                accent: Color(hex: 0xE50914),
                onAccent: .white,
                text: Color(hex: 0xE2E2E2),
                textSecondary: Color(hex: 0xB8B6B5),
                stroke: Color(hex: 0x3A2A29),
                danger: Color(hex: 0xFFB4AB)
            )
        case .cyanPurple:
            return Theme(
                background: Color(hex: 0x0E1416),
                surface: Color(hex: 0x1A2122),
                surfaceHigh: Color(hex: 0x252B2C),
                accent: Color(hex: 0x44D8F1),
                onAccent: Color(hex: 0x00363E),
                text: Color(hex: 0xDDE3E5),
                textSecondary: Color(hex: 0xBBC9CC),
                stroke: Color(hex: 0x2A3437),
                danger: Color(hex: 0xFFB4AB)
            )
        case .gold:
            return Theme(
                background: Color(hex: 0x0C0F0F),
                surface: Color(hex: 0x1E2020),
                surfaceHigh: Color(hex: 0x282A2B),
                accent: Color(hex: 0xD4AF37),
                onAccent: Color(hex: 0x241C00),
                text: Color(hex: 0xE2E2E2),
                textSecondary: Color(hex: 0xD4C8BA),
                stroke: Color(hex: 0x3A3325),
                danger: Color(hex: 0xFFB4AB)
            )
        case .emerald:
            return Theme(
                background: Color(hex: 0x0E150F),
                surface: Color(hex: 0x1A211B),
                surfaceHigh: Color(hex: 0x242C25),
                accent: Color(hex: 0x54E98A),
                onAccent: Color(hex: 0x003919),
                text: Color(hex: 0xDCE5DA),
                textSecondary: Color(hex: 0xBBCBBB),
                stroke: Color(hex: 0x26332A),
                danger: Color(hex: 0xFFB4AB)
            )
        case .midnight:
            return Theme(
                background: Color(hex: 0x030712),
                surface: Color(hex: 0x111827),
                surfaceHigh: Color(hex: 0x1E293B),
                accent: Color(hex: 0x3B82F6),
                onAccent: .white,
                text: Color(hex: 0xF1F5F9),
                textSecondary: Color(hex: 0x94A3B8),
                stroke: Color(hex: 0x243247),
                danger: Color(hex: 0xFFB4AB)
            )
        }
    }

    static let stream = Theme.make(.stream)
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = Theme.stream
}

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

extension View {
    /// Tarjeta oscura con borde sutil, el patrón visual de toda la app.
    func cardStyle(_ theme: Theme, padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .background(theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(theme.stroke, lineWidth: 1)
            )
    }
}
