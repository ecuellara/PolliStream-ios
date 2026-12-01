import Foundation
import Observation

/// Fuente de verdad de la sesión: cuentas guardadas y cuál está activa.
///
/// Port de `SessionDataStore`:
/// - máximo 3 cuentas,
/// - identificador `"{usuario}@{servidor}"`,
/// - al guardar una cuenta existente se actualiza y se activa.
///
/// Las credenciales viven en el Keychain; solo el id activo va en `UserDefaults`.
@MainActor
@Observable
final class SessionStore {
    private(set) var accounts: [XtreamCredentials] = []
    private(set) var activeAccountID: String?

    private let activeAccountKey = "pollistream.activeAccountID"
    private let keychainAccount = "accounts.v1"
    private let maxAccounts = 3

    var active: XtreamCredentials? {
        accounts.first { $0.id == activeAccountID }
    }

    var isLoggedIn: Bool { active != nil }

    init() {
        restore()
    }

    /// Añade o actualiza una cuenta y la deja activa.
    func add(_ credentials: XtreamCredentials) {
        if let index = accounts.firstIndex(where: { $0.id == credentials.id }) {
            accounts[index] = credentials
        } else {
            if accounts.count >= maxAccounts {
                accounts.removeFirst()
            }
            accounts.append(credentials)
        }
        activeAccountID = credentials.id
        persist()
    }

    /// Elimina una cuenta. Si era la activa, pasa a la primera disponible.
    func remove(id: String) {
        accounts.removeAll { $0.id == id }
        if activeAccountID == id {
            activeAccountID = accounts.first?.id
        }
        persist()
    }

    func setActive(id: String) {
        guard accounts.contains(where: { $0.id == id }) else { return }
        activeAccountID = id
        persist()
    }

    /// Cierra la sesión activa sin borrar las cuentas guardadas (igual que
    /// `clearSession()` en Android).
    func logout() {
        activeAccountID = nil
        UserDefaults.standard.removeObject(forKey: activeAccountKey)
    }

    // MARK: - Persistencia

    private func persist() {
        if let data = try? JSONEncoder().encode(accounts) {
            Keychain.set(data, account: keychainAccount)
        }
        if let activeAccountID {
            UserDefaults.standard.set(activeAccountID, forKey: activeAccountKey)
        } else {
            UserDefaults.standard.removeObject(forKey: activeAccountKey)
        }
    }

    private func restore() {
        if let data = Keychain.get(account: keychainAccount),
           let decoded = try? JSONDecoder().decode([XtreamCredentials].self, from: data) {
            accounts = decoded
        }
        let storedActive = UserDefaults.standard.string(forKey: activeAccountKey)
        if let storedActive, accounts.contains(where: { $0.id == storedActive }) {
            activeAccountID = storedActive
        } else {
            activeAccountID = accounts.first?.id
        }
    }
}
