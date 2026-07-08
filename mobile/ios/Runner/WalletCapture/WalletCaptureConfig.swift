import Foundation
import Security

enum WalletCaptureConfig {
    static let appGroupId = "group.com.sprout.budget"
    static let keychainService = "com.example.sproutMobile.walletCapture"
    static let apiBaseUrlKey = "apiBaseUrl"
    static let authTokenKey = "authToken"
    static let refreshTokenKey = "refreshToken"
    static let bgTaskIdentifier = "com.example.sproutMobile.walletCaptureSync"

    static var isConfigured: Bool {
        guard let baseUrl = apiBaseUrl?.trimmingCharacters(in: .whitespacesAndNewlines),
              !baseUrl.isEmpty else {
            return false
        }
        return URL(string: normalizedBaseUrl(baseUrl)) != nil
    }

    static var hasAuthCredentials: Bool {
        let access = authToken?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let refresh = refreshToken?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return !access.isEmpty || !refresh.isEmpty
    }

    static var apiBaseUrl: String? {
        readKeychain(key: apiBaseUrlKey)
    }

    static var authToken: String? {
        readKeychain(key: authTokenKey)
    }

    static var refreshToken: String? {
        readKeychain(key: refreshTokenKey)
    }

    static func configure(baseUrl: String, authToken: String?, refreshToken: String?) {
        writeKeychain(key: apiBaseUrlKey, value: normalizedBaseUrl(baseUrl))
        writeKeychain(key: authTokenKey, value: authToken ?? "")
        writeKeychain(key: refreshTokenKey, value: refreshToken ?? "")
    }

    static func updateTokens(accessToken: String, refreshToken: String) {
        writeKeychain(key: authTokenKey, value: accessToken)
        writeKeychain(key: refreshTokenKey, value: refreshToken)
    }

    static func clearCredentials() {
        deleteKeychain(key: apiBaseUrlKey)
        deleteKeychain(key: authTokenKey)
        deleteKeychain(key: refreshTokenKey)
    }

    static func normalizedBaseUrl(_ baseUrl: String) -> String {
        var trimmed = baseUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") {
            trimmed.removeLast()
        }
        return trimmed
    }

    static func walletCaptureURL() -> URL? {
        guard let base = apiBaseUrl else { return nil }
        return URL(string: "\(normalizedBaseUrl(base))/api/v1/transactions/ingest/wallet")
    }

    static func walletCaptureBatchURL() -> URL? {
        guard let base = apiBaseUrl else { return nil }
        return URL(string: "\(normalizedBaseUrl(base))/api/v1/transactions/ingest/wallet/batch")
    }

    private static func readKeychain(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        return value
    }

    private static func writeKeychain(key: String, value: String) {
        deleteKeychain(key: key)

        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    private static func deleteKeychain(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
