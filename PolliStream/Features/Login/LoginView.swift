import SwiftUI

struct LoginView: View {
    @Environment(SessionStore.self) private var sessions
    @Environment(\.theme) private var theme

    @State private var server = ""
    @State private var username = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    private var canSubmit: Bool {
        !server.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !password.isEmpty
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [theme.background, Color(hex: 0x05070C)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 22) {
                    header

                    if !sessions.accounts.isEmpty {
                        savedAccounts
                    }

                    form
                    submitButton

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(theme.danger)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                    }

                    footer
                }
                .padding(24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    // MARK: - Partes

    private var header: some View {
        VStack(spacing: 10) {
            LogoMark(color: theme.accent, scale: 1.6)

            Text("POLLISTREAM")
                .font(.system(size: 24, weight: .bold))
                .tracking(3)
                .foregroundStyle(theme.text)

            Text("Conecta tu suscripción de TV")
                .font(.subheadline)
                .foregroundStyle(theme.textSecondary)
        }
        .padding(.top, 28)
        .padding(.bottom, 4)
    }

    private var savedAccounts: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Cuentas guardadas")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(theme.textSecondary)

            ForEach(sessions.accounts) { account in
                Button {
                    sessions.setActive(id: account.id)
                } label: {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(theme.accent.opacity(0.15))
                            .frame(width: 32, height: 32)
                            .overlay(
                                Text(String(account.username.prefix(1)).uppercased())
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(theme.accent)
                            )

                        VStack(alignment: .leading, spacing: 1) {
                            Text(account.username)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(theme.text)
                            Text(account.server)
                                .font(.caption2)
                                .foregroundStyle(theme.textSecondary)
                                .lineLimit(1)
                        }

                        Spacer()

                        Text("Entrar")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.accent)
                    }
                    .padding(10)
                    .background(theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .cardStyle(theme)
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            field("Servidor") {
                TextField("http://mi-panel.com:8080", text: $server)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .textContentType(.URL)
            }

            field("Usuario") {
                TextField("usuario", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(.username)
            }

            field("Contraseña") {
                SecureField("contraseña", text: $password)
                    .textContentType(.password)
            }
        }
        .cardStyle(theme)
    }

    private func field<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(theme.textSecondary)
            content()
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(theme.surfaceHigh)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .foregroundStyle(theme.text)
        }
    }

    private var submitButton: some View {
        Button {
            Task { await submit() }
        } label: {
            HStack(spacing: 10) {
                if isLoading {
                    ProgressView().tint(theme.onAccent)
                }
                Text(isLoading ? "Conectando…" : "Entrar")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(theme.onAccent)
            .background(canSubmit ? theme.accent : theme.accent.opacity(0.35))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!canSubmit || isLoading)
    }

    private var footer: some View {
        VStack(spacing: 6) {
            Text("PolliStream no incluye ni aloja contenido.")
                .font(.caption2)
                .foregroundStyle(theme.textSecondary)
            Text("Necesitas tu propia suscripción con el proveedor de TV.")
                .font(.caption2)
                .foregroundStyle(theme.textSecondary.opacity(0.8))
        }
        .multilineTextAlignment(.center)
        .padding(.top, 6)
    }

    // MARK: - Acción

    @MainActor
    private func submit() async {
        guard canSubmit, !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let credentials = XtreamCredentials(
            server: server,
            username: username,
            password: password
        )

        do {
            let api = XtreamAPI(credentials: credentials)
            try await api.login()
            sessions.add(credentials)
            password = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
