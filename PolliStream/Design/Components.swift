import SwiftUI

// MARK: - Marca

struct LogoMark: View {
    var color: Color
    var scale: CGFloat = 1

    var body: some View {
        HStack(alignment: .bottom, spacing: 3) {
            Capsule().fill(color).frame(width: 5 * scale, height: 13 * scale)
            Capsule().fill(color).frame(width: 5 * scale, height: 20 * scale)
            Capsule().fill(color).frame(width: 5 * scale, height: 16 * scale)
        }
        .rotationEffect(.degrees(-14))
        .accessibilityHidden(true)
    }
}

struct BrandLockup: View {
    @Environment(\.theme) private var theme
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 10) {
            LogoMark(color: theme.accent)
            Text("POLLISTREAM")
                .font(.system(size: compact ? 14 : 16, weight: .semibold))
                .tracking(1.6)
                .foregroundStyle(theme.text)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("PolliStream")
    }
}

// MARK: - Imágenes

struct RemoteImage: View {
    let url: URL?
    var fit: Bool = false
    @Environment(\.theme) private var theme

    var body: some View {
        AsyncImage(
            url: url,
            transaction: Transaction(animation: .easeOut(duration: 0.2))
        ) { phase in
            switch phase {
            case .success(let image):
                if fit {
                    image.resizable().scaledToFit()
                } else {
                    image.resizable().scaledToFill()
                }
            case .failure:
                placeholder
            case .empty:
                placeholder.overlay(ProgressView().tint(theme.textSecondary))
            @unknown default:
                placeholder
            }
        }
    }

    private var placeholder: some View {
        theme.surfaceHigh.overlay(
            Image(systemName: "photo")
                .font(.title3)
                .foregroundStyle(theme.textSecondary.opacity(0.55))
        )
    }
}

// MARK: - Tarjetas

struct HeroPosterCard: View {
    let title: String
    let subtitle: String?
    let posterURL: URL?
    var height: CGFloat = 250

    @Environment(\.theme) private var theme

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RemoteImage(url: posterURL)

            LinearGradient(
                colors: [.clear, .black.opacity(0.15), .black.opacity(0.88)],
                startPoint: .center,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: height > 280 ? 20 : 17, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .shadow(radius: 6, y: 2)

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(1)
                }
            }
            .padding(14)
        }
        .frame(width: height * 0.67, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(theme.stroke.opacity(0.6), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct WideCard: View {
    let title: String
    let subtitle: String?
    let imageURL: URL?
    var progress: Double? = nil
    var showsRemove = false
    var onRemove: (() -> Void)? = nil
    var width: CGFloat = 230
    var isHighlighted = false

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                RemoteImage(url: imageURL)
                    .frame(width: width, height: width * 0.56)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                if showsRemove, let onRemove {
                    Button(action: onRemove) {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(7)
                            .background(.black.opacity(0.42), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .padding(8)
                    .accessibilityLabel("Quitar de continuar viendo")
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isHighlighted ? theme.accent : theme.stroke.opacity(0.5),
                            lineWidth: isHighlighted ? 1.6 : 1)
            )

            if let progress {
                ProgressBar(value: progress)
                    .frame(width: width)
            }

            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(theme.text)
                .lineLimit(1)

            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
            }
        }
        .frame(width: width, alignment: .leading)
    }
}

struct PosterCard: View {
    let title: String
    let posterURL: URL?
    var subtitle: String?
    var badge: String?
    var width: CGFloat = 118

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            RemoteImage(url: posterURL)
                .frame(width: width, height: width * 1.5)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(theme.stroke.opacity(0.5), lineWidth: 1)
                )
                .overlay(alignment: .topTrailing) {
                    if let badge {
                        Text(badge)
                            .font(.system(size: 9, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(.black.opacity(0.55), in: Capsule())
                            .foregroundStyle(.white)
                            .padding(6)
                    }
                }

            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(theme.text)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
            }
        }
        .frame(width: width, alignment: .leading)
    }
}

// MARK: - Piezas de UI

struct ProgressBar: View {
    let value: Double
    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(theme.surfaceHigh)
                Capsule()
                    .fill(theme.accent)
                    .frame(width: proxy.size.width * min(max(value, 0), 1))
            }
        }
        .frame(height: 3)
        .accessibilityLabel("Progreso")
        .accessibilityValue("\(Int(value * 100)) por ciento")
    }
}

struct SectionHeader: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .center) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(theme.textSecondary)

            Spacer()

            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(theme.text)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(theme.surfaceHigh, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct CategoryChips: View {
    let categories: [Category]
    @Binding var selection: String?
    var allTitle: String = "Todo"
    var allowsAll: Bool = true

    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if allowsAll {
                    chip(title: allTitle, isSelected: selection == nil) {
                        selection = nil
                    }
                }
                ForEach(categories) { category in
                    chip(title: category.name, isSelected: selection == category.id) {
                        selection = category.id
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .scrollClipDisabled()
    }

    private func chip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(isSelected ? theme.onAccent : theme.text)
                .background(isSelected ? theme.accent : theme.surfaceHigh)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct MessageState: View {
    let icon: String
    let title: String
    let message: String?
    var retryTitle: String? = nil
    var retry: (() -> Void)? = nil

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30))
                .foregroundStyle(theme.textSecondary)

            Text(title)
                .font(.headline)
                .foregroundStyle(theme.text)
                .multilineTextAlignment(.center)

            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(theme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if let retryTitle, let retry {
                Button(retryTitle, action: retry)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(theme.onAccent)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(theme.accent, in: Capsule())
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
        .padding(.horizontal, 24)
    }
}

struct SkeletonRow: View {
    var cardWidth: CGFloat = 118
    var cardHeight: CGFloat = 177
    var count: Int = 4

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 12) {
            ForEach(0..<count, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(theme.surfaceHigh.opacity(0.65))
                    .frame(width: cardWidth, height: cardHeight)
            }
        }
    }
}

struct PrimaryButtonLabel: View {
    let title: String
    var icon: String? = nil

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 8) {
            if let icon {
                Image(systemName: icon)
            }
            Text(title)
                .fontWeight(.semibold)
        }
        .foregroundStyle(theme.onAccent)
        .padding(.horizontal, 18)
        .padding(.vertical, 11)
        .background(theme.accent, in: Capsule())
    }
}

struct RatingPill: View {
    let text: String
    @Environment(\.theme) private var theme

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(theme.text)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(theme.surfaceHigh, in: Capsule())
    }
}

struct ChannelTile: View {
    let channel: LiveStream
    var width: CGFloat = 110

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 8) {
            RemoteImage(url: channel.iconURL, fit: true)
                .frame(width: width, height: width * 0.62)
                .background(theme.surfaceHigh)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(theme.stroke.opacity(0.5), lineWidth: 1)
                )

            Text(channel.name)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(theme.text)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(height: 28, alignment: .top)
        }
        .frame(width: width)
    }
}
