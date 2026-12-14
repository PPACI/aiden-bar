import Foundation
import Security

public struct FellowSession: Codable, Sendable, Equatable {
    public var accessToken: String
    public var refreshToken: String
    public var deviceId: String?
    public var displayName: String?

    public init(accessToken: String, refreshToken: String, deviceId: String? = nil, displayName: String? = nil) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.deviceId = deviceId
        self.displayName = displayName
    }
}

public protocol SessionStore: Sendable {
    func load() throws -> FellowSession?
    func save(_ session: FellowSession) throws
    func clear() throws
}

public enum KeychainStoreError: Error, LocalizedError {
    case unexpectedStatus(OSStatus)

    public var errorDescription: String? {
        switch self {
        case let .unexpectedStatus(status):
            return "Keychain error (OSStatus \(status))"
        }
    }
}

/// Stores OAuth/JWT session tokens in macOS Keychain. Passwords are never persisted.
public final class KeychainSessionStore: SessionStore {
    private let service: String
    private let account: String

    public init(service: String = "com.ppaci.aiden-bar", account: String = "fellow-session") {
        self.service = service
        self.account = account
    }

    public func load() throws -> FellowSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess, let data = result as? Data else {
            throw KeychainStoreError.unexpectedStatus(status)
        }
        return try JSONDecoder().decode(FellowSession.self, from: data)
    }

    public func save(_ session: FellowSession) throws {
        let data = try JSONEncoder().encode(session)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery.merge(attributes) { _, new in new }
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw KeychainStoreError.unexpectedStatus(addStatus)
            }
            return
        }
        guard updateStatus == errSecSuccess else {
            throw KeychainStoreError.unexpectedStatus(updateStatus)
        }
    }

    public func clear() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainStoreError.unexpectedStatus(status)
        }
    }
}
