import Foundation
import Security

enum KeychainError: Error, LocalizedError {
    case itemNotFound
    case unexpectedData
    case unhandledError(OSStatus)

    var errorDescription: String? {
        switch self {
        case .itemNotFound: return "API key not found in Keychain"
        case .unexpectedData: return "Unexpected data format in Keychain"
        case .unhandledError(let status): return "Keychain error: \(status)"
        }
    }
}

struct KeychainService {
    static let serviceName = "ClaudeSpend"
    static let accountName = "admin-api-key"

    // MARK: - Read

    static func readAPIKey() throws -> String {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: serviceName,
            kSecAttrAccount: accountName,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status != errSecItemNotFound else { throw KeychainError.itemNotFound }
        guard status == errSecSuccess else { throw KeychainError.unhandledError(status) }
        guard let data = result as? Data,
              let key = String(data: data, encoding: .utf8) else {
            throw KeychainError.unexpectedData
        }
        return key
    }

    // MARK: - Write

    static func saveAPIKey(_ key: String) throws {
        guard let data = key.data(using: .utf8) else { throw KeychainError.unexpectedData }

        // Try update first
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: serviceName,
            kSecAttrAccount: accountName
        ]
        let update: [CFString: Any] = [kSecValueData: data]
        var status = SecItemUpdate(query as CFDictionary, update as CFDictionary)

        if status == errSecItemNotFound {
            // Insert new item
            var newItem = query
            newItem[kSecValueData] = data
            status = SecItemAdd(newItem as CFDictionary, nil)
        }

        guard status == errSecSuccess else { throw KeychainError.unhandledError(status) }
    }

    // MARK: - Delete

    static func deleteAPIKey() throws {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: serviceName,
            kSecAttrAccount: accountName
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unhandledError(status)
        }
    }

    // MARK: - Convenience

    static var hasAPIKey: Bool {
        (try? readAPIKey()) != nil
    }
}
