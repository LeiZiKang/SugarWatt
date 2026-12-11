import Foundation
import Security

/// Lightweight Keychain wrapper shared by macOS, iOS, watchOS and their widgets.
/// Stores the personal MCP address (which embeds device serial and access token) securely,
/// and optionally syncs it end-to-end encrypted via iCloud Keychain (`kSecAttrSynchronizable`).
public enum SecureStore {
    private static let service = "KangCharge"

    private struct Target {
        let accessGroup: String?
        let useDataProtection: Bool
    }

    private static func baseQuery(_ key: String, target: Target) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
        ]
        if let accessGroup = target.accessGroup {
            query[kSecAttrAccessGroup as String] = accessGroup
        }
        #if os(macOS)
        if target.useDataProtection {
            query[kSecUseDataProtectionKeychain as String] = kCFBooleanTrue as Any
        }
        #endif
        return query
    }

    public static func string(forKey key: String) -> String? {
        // Prefer iCloud-synced items in the shared keychain group before falling back to local items.
        for syncFlag in [kCFBooleanTrue as Any, kCFBooleanFalse as Any] {
            for target in candidateTargets {
                var query = baseQuery(key, target: target)
                query[kSecAttrSynchronizable as String] = syncFlag
                query[kSecReturnData as String] = true
                query[kSecMatchLimit as String] = kSecMatchLimitOne
                var result: AnyObject?
                if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
                   let data = result as? Data, let value = String(data: data, encoding: .utf8) {
                    return value
                }
            }
        }
        return nil
    }

    /// Returns true when the key already exists as an iCloud-synced entry in the shared keychain group.
    public static func hasSynchronizable(forKey key: String) -> Bool {
        guard let group = AppConfig.keychainGroup else { return false }
        var query = baseQuery(key, target: Target(accessGroup: group, useDataProtection: true))
        query[kSecAttrSynchronizable as String] = kCFBooleanTrue as Any
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        return SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess
    }

    @discardableResult
    public static func set(_ value: String?, forKey key: String, synchronizable: Bool = false) -> Bool {
        for target in deletionTargets {
            var query = baseQuery(key, target: target)
            query[kSecAttrSynchronizable as String] = kSecAttrSynchronizableAny
            SecItemDelete(query as CFDictionary)
        }
        guard let value, !value.isEmpty else { return true }

        let data = Data(value.utf8)
        if synchronizable, let group = AppConfig.keychainGroup {
            var query = baseQuery(key, target: Target(accessGroup: group, useDataProtection: true))
            query[kSecValueData as String] = data
            query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            query[kSecAttrSynchronizable as String] = kCFBooleanTrue as Any
            if SecItemAdd(query as CFDictionary, nil) == errSecSuccess {
                return true
            }
        }

        for target in candidateTargets {
            var query = baseQuery(key, target: target)
            query[kSecValueData as String] = data
            query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            query[kSecAttrSynchronizable as String] = kCFBooleanFalse as Any
            if SecItemAdd(query as CFDictionary, nil) == errSecSuccess {
                return true
            }
        }
        return false
    }

    /// Shared cross-platform keychain group first; fall back to legacy App Group and default keychain.
    private static var candidateTargets: [Target] {
        var targets: [Target] = []
        if let keychainGroup = AppConfig.keychainGroup {
            targets.append(Target(accessGroup: keychainGroup, useDataProtection: true))
        }
        if let appGroup = AppConfig.appGroup, appGroup != AppConfig.keychainGroup {
            targets.append(Target(accessGroup: appGroup, useDataProtection: false))
        }
        targets.append(Target(accessGroup: nil, useDataProtection: false))
        return targets
    }

    private static var deletionTargets: [Target] {
        var targets = candidateTargets
        #if os(macOS)
        if let keychainGroup = AppConfig.keychainGroup {
            targets.append(Target(accessGroup: keychainGroup, useDataProtection: false))
        }
        targets.append(Target(accessGroup: nil, useDataProtection: true))
        #endif
        return targets
    }
}
