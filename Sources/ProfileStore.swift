import Security
import Foundation

enum ProfileStore {
    private static let key: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "local.alabash.guard",
        kSecAttrAccount as String: "SFace-v1"
    ]

    static func load() throws -> FaceProfile? {
        var query = key
        query[kSecReturnData as String] = true
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = item as? Data,
              let profile = FaceProfile(try JSONDecoder().decode([Float].self, from: data)) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return profile
    }

    static func save(_ profile: FaceProfile?) throws {
        let status: OSStatus
        if let profile {
            let value = [kSecValueData as String: try JSONEncoder().encode(profile.vector)]
            let update = SecItemUpdate(key as CFDictionary, value as CFDictionary)
            if update == errSecItemNotFound {
                var item = key
                item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
                item[kSecValueData as String] = value[kSecValueData as String]
                status = SecItemAdd(item as CFDictionary, nil)
            } else { status = update }
        } else {
            status = SecItemDelete(key as CFDictionary)
            if status == errSecItemNotFound { return }
        }
        guard status == errSecSuccess else { throw CocoaError(.fileWriteUnknown) }
    }
}
