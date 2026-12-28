import APIClient
import Foundation
import Security
import os

/// Keeps the signed-in session in the Keychain, readable after the phone's
/// first unlock so background sync can use it, and never copied to another
/// device by a backup.
public struct KeychainVault: SessionVault {
    private static let log = Logger(subsystem: "app.topset", category: "keychain")
    private let service: String

    public init(service: String = "app.topset.Topset.session") {
        self.service = service
    }

    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "supabase",
        ]
    }

    public func load() -> AuthSession? {
        var search = query
        search[kSecReturnData as String] = true
        search[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(search as CFDictionary, &item) == errSecSuccess, let data = item as? Data else {
            return nil
        }
        return Diagnostics.attempt { try JSONDecoder().decode(AuthSession.self, from: data) }
    }

    public var isLocked: Bool { SecItemCopyMatching(query as CFDictionary, nil) == errSecInteractionNotAllowed }

    public func save(_ session: AuthSession) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(session) }) else { return }
        SecItemDelete(query as CFDictionary)
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(item as CFDictionary, nil)
        if status != errSecSuccess {
            Self.log.error("Could not keep the session: \(status, privacy: .public)")
            Diagnostics.report(NSError(domain: NSOSStatusErrorDomain, code: Int(status)), area: "keychain.save")
        }
    }

    public func clear() {
        SecItemDelete(query as CFDictionary)
    }
}
