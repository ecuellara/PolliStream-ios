import SwiftUI

struct ProfileView: View {
    @Environment(\.theme) private var theme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(SessionStore.self) private var sessions
    @Environment(SettingsStore.self) private var settings
    @Environment(LibraryStore.self) private var library
    @Environment(CatalogStore.self) private var catalog

    @State private var showClearDialog = false

    private var paletteBinding: Binding<ThemePalette> {
        Binding(get: { settings.palette }, set: { settings.setPalette($0) })
    }

    private var formatBinding: Binding<LiveStreamFormat> {
        Binding(get: { settings.liveFormat }, set: { settings.setLiveFormat($0) })
    }

    private var qualityBinding: Binding<VideoQuality> {
        Binding(get: { settings.preferredQuality }, set: { settings.setQuality($0) })
    }

    private var hideAdultBinding: Binding<Bool> {
        Binding(get: { settings.hideAdult }, set: { settings.setHideAdult($0) })
    }

    private var autoplayBinding: Binding<Bool> {
        Binding(get: { settings.autoplayNext }, set: { settings.setAutoplayNext($0) })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                accountCard
                accountsCard
                preferencesCard
                dataCard
                aboutCard
            }
            .padding(20)
            .frame(maxWidth: sizeClass == .compact ? .infinity : 720, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background.ignoresSafeArea())
        .navigationTitle("Perfil")
        .navigationBarTitleDisplayMode(.large)
        .confirmationDialog(
            "¿Borrar historial y favoritos?",
            isPresented: $showClearDialog,
            titleVisibility: .visible
        ) {
            Button("Borrar todo", role: .destructive) {
                library.clearAll()
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Las cuentas guardadas y los ajustes no se modifican.")
        }
    }

    // MARK: - Cuenta

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(theme.accent.opacity(0.15))
                    Image(systemName: "person.fill")
                        .foregroundStyle(theme.accent)
                }
                .frame(width: 46, height: 46)

                VStack(alignment: .leading, spacing: 2) {
                    Text(sessions.active?.username ?? "Sin sesión")
                        .font(.headline)
                        .foregroundStyle(theme.text)
                    Text(sessions.active?.server ?? "")
                        .font(.caption2)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()
            }

            HStack(spacing: 10) {
                Button("Añadir / cambiar cuenta") {
                    sessions.logout()
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(theme.onAccent)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(theme.accent, in: Capsule())

                Spacer()

                Button("Cerrar sesión") {
                    sessions.logout()
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(theme.textSecondary)
            }
        }
        .cardStyle(theme)
    }

    private var accountsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cuentas guardadas (\(sessions.accounts.count) de 3)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(theme.textSecondary)

            ForEach(sessions.accounts) { account in
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(account.username)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(theme.text)
                        Text(account.server)
                            .font(.caption2)
                            .foregroundStyle(theme.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    if sessions.activeAccountID == account.id {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(theme.accent)
                    } else {
                        Button("Usar") {
                            sessions.setActive(id: account.id)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.accent)
                    }

                    Button(role: .destructive) {
                        sessions.remove(id: account.id)
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundStyle(theme.danger)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Eliminar cuenta \(account.username)")
                }
                .padding(.vertical, 2)
            }
        }
        .cardStyle(theme)
    }

    // MARK: - Ajustes

    private var preferencesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Reproducción y apariencia")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(theme.textSecondary)

            Picker("Tema", selection: paletteBinding) {
                ForEach(ThemePalette.allCases) { palette in
                    Text(palette.label).tag(palette)
                }
            }
            .pickerStyle(.menu)
            .tint(theme.accent)

            Picker("Formato en vivo", selection: formatBinding) {
                ForEach(LiveStreamFormat.allCases) { format in
                    Text(format.label).tag(format)
                }
            }
            .pickerStyle(.menu)
            .tint(theme.accent)

            Picker("Calidad preferida", selection: qualityBinding) {
                ForEach(VideoQuality.allCases) { quality in
                    Text(quality.rawValue.uppercased()).tag(quality)
                }
            }
            .pickerStyle(.menu)
            .tint(theme.accent)

            Divider().overlay(theme.stroke)

            Toggle("Ocultar categorías para adultos", isOn: hideAdultBinding)
                .font(.footnote)
                .foregroundStyle(theme.text)
                .tint(theme.accent)

            Toggle("Reproducir siguiente episodio", isOn: autoplayBinding)
                .font(.footnote)
                .foregroundStyle(theme.text)
                .tint(theme.accent)

            Text("El formato TS se intenta primero con AVPlayer; si falla, cambia solo a VLC. MKV y AVI necesitan VLCKit para verse dentro de la app.")
                .font(.caption2)
                .foregroundStyle(theme.textSecondary)
        }
        .cardStyle(theme)
    }

    // MARK: - Datos

    private var dataCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Datos locales")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(theme.textSecondary)

            HStack {
                Text("Historial")
                    .font(.footnote)
                    .foregroundStyle(theme.text)
                Spacer()
                Text("\(library.progress.count)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(theme.textSecondary)
            }

            HStack {
                Text("Favoritos")
                    .font(.footnote)
                    .foregroundStyle(theme.text)
                Spacer()
                Text("\(library.favorites.count)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(theme.textSecondary)
            }

            Button("Borrar historial y favoritos") {
                showClearDialog = true
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(theme.danger)

            Text("Contenido cargado: \(catalog.loadedMovieCount) películas, \(catalog.loadedSeriesCount) series y \(catalog.loadedLiveCount) canales.")
                .font(.caption2)
                .foregroundStyle(theme.textSecondary)
        }
        .cardStyle(theme)
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PolliStream para iOS")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(theme.text)

            Text("Versión \(appVersion)")
                .font(.caption2)
                .foregroundStyle(theme.textSecondary)

            Text("Reproductor para tu propia suscripción. La app no incluye ni aloja contenido; todas las listas y credenciales son tuyas.")
                .font(.caption2)
                .foregroundStyle(theme.textSecondary)
        }
        .cardStyle(theme)
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
