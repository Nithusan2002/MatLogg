import Foundation
import Security

protocol KeychainClient {
    func add(_ attributes: [String: Any]) -> OSStatus
    func update(_ query: [String: Any], attributes: [String: Any]) -> OSStatus
    func copyMatching(_ query: [String: Any]) -> (status: OSStatus, data: Data?)
    func delete(_ query: [String: Any]) -> OSStatus
}

struct SystemKeychainClient: KeychainClient {
    func add(_ attributes: [String: Any]) -> OSStatus {
        SecItemAdd(attributes as CFDictionary, nil)
    }

    func update(_ query: [String: Any], attributes: [String: Any]) -> OSStatus {
        SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
    }

    func copyMatching(_ query: [String: Any]) -> (status: OSStatus, data: Data?) {
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        return (status, result as? Data)
    }

    func delete(_ query: [String: Any]) -> OSStatus {
        SecItemDelete(query as CFDictionary)
    }
}

final class AuthService {
    private static let keychainService = "app.matlogg.auth"
    private static let legacyTokenAccount = "matlogg_auth"

    private let userDefaultsKey = "ml_current_user"
    private let localProfileKey = "ml_local_profile"
    private let localModeActiveKey = "ml_local_mode_active"
    private let accountRestoreBlockedKey = "ml_account_restore_blocked"
    private let tokenKeychainKey = "ml_auth_token"
    private let defaults: UserDefaults
    private let keychain: any KeychainClient

    init(
        defaults: UserDefaults = .standard,
        keychain: any KeychainClient = SystemKeychainClient()
    ) {
        self.defaults = defaults
        self.keychain = keychain
    }

    func isAccountRestoreBlocked() -> Bool {
        defaults.bool(forKey: accountRestoreBlockedKey)
    }

    func setAccountRestoreBlocked(_ blocked: Bool) {
        defaults.set(blocked, forKey: accountRestoreBlockedKey)
    }
    
    func pendingLocalDataLink() -> PendingLocalDataLink? {
        guard let data = defaults.data(forKey: "ml_pending_local_data_link") else { return nil }
        return try? JSONDecoder().decode(PendingLocalDataLink.self, from: data)
    }

    func setPendingLocalDataLink(_ link: PendingLocalDataLink?) {
        if let link, let data = try? JSONEncoder().encode(link) {
            defaults.set(data, forKey: "ml_pending_local_data_link")
        } else {
            defaults.removeObject(forKey: "ml_pending_local_data_link")
        }
    }

    func pendingProfileDeletion() -> PendingProfileDeletion? {
        guard let data = defaults.data(forKey: "ml_pending_profile_deletion") else { return nil }
        return try? JSONDecoder().decode(PendingProfileDeletion.self, from: data)
    }

    func setPendingProfileDeletion(_ deletion: PendingProfileDeletion?) {
        if let deletion, let data = try? JSONEncoder().encode(deletion) {
            defaults.set(data, forKey: "ml_pending_profile_deletion")
        } else {
            defaults.removeObject(forKey: "ml_pending_profile_deletion")
        }
    }

    func removeOnboardingCompletion(userId: UUID) {
        defaults.removeObject(forKey: onboardingKey(userId))
    }

    func storeUser(_ user: User) {
        if let encoded = try? JSONEncoder().encode(user) {
            defaults.set(encoded, forKey: userDefaultsKey)
        }
    }
    
    func getStoredUser() -> User? {
        guard let data = defaults.data(forKey: userDefaultsKey),
              let user = try? JSONDecoder().decode(User.self, from: data) else {
            return nil
        }
        return user
    }

    func activateLocalProfile() -> User {
        let user: User
        if let data = defaults.data(forKey: localProfileKey),
           let stored = try? JSONDecoder().decode(User.self, from: data) {
            user = stored
        } else {
            user = .local(id: UUID())
            if let encoded = try? JSONEncoder().encode(user) {
                defaults.set(encoded, forKey: localProfileKey)
            }
        }
        defaults.set(true, forKey: localModeActiveKey)
        return user
    }

    func getActiveLocalProfile() -> User? {
        guard defaults.bool(forKey: localModeActiveKey),
              let data = defaults.data(forKey: localProfileKey),
              let user = try? JSONDecoder().decode(User.self, from: data) else { return nil }
        return user
    }

    func consumeLocalProfile() {
        defaults.removeObject(forKey: localProfileKey)
        defaults.removeObject(forKey: localModeActiveKey)
    }

    func deactivateLocalMode() {
        defaults.removeObject(forKey: localModeActiveKey)
    }

    func hasCompletedOnboarding(userId: UUID) -> Bool {
        defaults.bool(forKey: onboardingKey(userId))
    }

    func onboardingCompletion(userId: UUID) -> Bool? {
        defaults.object(forKey: onboardingKey(userId)) as? Bool
    }

    func setOnboardingCompleted(_ completed: Bool, userId: UUID) {
        defaults.set(completed, forKey: onboardingKey(userId))
    }

    @discardableResult
    func storeToken(_ token: String) -> Bool {
        guard !token.isEmpty else { return false }
        return storeCredentialData(Data(token.utf8))
    }

    @discardableResult
    func storeTokens(_ tokens: AuthTokens) -> Bool {
        guard !tokens.accessToken.isEmpty,
              tokens.refreshToken?.isEmpty != true,
              let tokenData = try? JSONEncoder().encode(tokens) else {
            return false
        }
        return storeCredentialData(tokenData)
    }

    private func storeCredentialData(_ tokenData: Data) -> Bool {

        let attributes: [String: Any] = [
            kSecValueData as String: tokenData,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let updateStatus = keychain.update(tokenQuery, attributes: attributes)
        if updateStatus == errSecSuccess {
            _ = keychain.delete(legacyTokenQuery)
            return true
        }
        guard updateStatus == errSecItemNotFound else {
            return false
        }

        guard keychain.add(tokenQuery.merging(attributes) { _, new in new }) == errSecSuccess else {
            return false
        }
        _ = keychain.delete(legacyTokenQuery)
        return true
    }
    
    func getStoredToken() -> String? {
        let query = tokenQuery.merging([
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]) { _, new in new }
        let result = keychain.copyMatching(query)

        if result.status == errSecSuccess,
           let data = result.data,
           let credentials = try? JSONDecoder().decode(AuthTokens.self, from: data) {
            return credentials.accessToken
        }
        if let token = decodedToken(from: result) {
            return token
        }
        guard result.status == errSecItemNotFound else { return nil }

        let legacyResult = keychain.copyMatching(legacyTokenQuery.merging([
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]) { _, new in new })
        guard let legacyToken = decodedToken(from: legacyResult) else { return nil }
        _ = storeToken(legacyToken)
        return legacyToken
    }

    func getStoredRefreshToken() -> String? {
        let query = tokenQuery.merging([
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]) { _, new in new }
        let result = keychain.copyMatching(query)
        guard result.status == errSecSuccess,
              let data = result.data,
              let credentials = try? JSONDecoder().decode(AuthTokens.self, from: data) else {
            return nil
        }
        return credentials.refreshToken
    }
    
    @discardableResult
    func clearStoredCredentials() -> Bool {
        defaults.removeObject(forKey: userDefaultsKey)
        let currentStatus = keychain.delete(tokenQuery)
        let legacyStatus = keychain.delete(legacyTokenQuery)
        return isSuccessfulDeletion(currentStatus) && isSuccessfulDeletion(legacyStatus)
    }

    private var tokenQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecAttrAccount as String: tokenKeychainKey
        ]
    }

    private var legacyTokenQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: Self.legacyTokenAccount
        ]
    }

    private func decodedToken(from result: (status: OSStatus, data: Data?)) -> String? {
        guard result.status == errSecSuccess,
              let data = result.data,
              let token = String(data: data, encoding: .utf8),
              !token.isEmpty else { return nil }
        return token
    }

    private func isSuccessfulDeletion(_ status: OSStatus) -> Bool {
        status == errSecSuccess || status == errSecItemNotFound
    }

    private func onboardingKey(_ userId: UUID) -> String {
        "ml_onboarding_complete_\(userId.uuidString)"
    }
}
