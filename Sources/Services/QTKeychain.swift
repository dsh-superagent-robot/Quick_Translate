// Architecture: EventDrivenState
// Layer: Infrastructure
import Foundation
import Security

enum QTKeychain {
    private static let qtService = "com.acomia.acomous.aconative"
    private static let qtAccount = "qt.guid"

    static func qtDeviceIdentifier() -> String {
        if let qtExisting = qtRead(), !qtExisting.isEmpty {
            return qtExisting
        }
        let qtNew = UUID().uuidString
        qtWrite(qtNew)
        return qtNew
    }

    private static func qtRead() -> String? {
        let qtQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: qtService,
            kSecAttrAccount as String: qtAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var qtItem: CFTypeRef?
        let qtStatus = SecItemCopyMatching(qtQuery as CFDictionary, &qtItem)
        guard qtStatus == errSecSuccess,
              let qtData = qtItem as? Data,
              let qtValue = String(data: qtData, encoding: .utf8) else {
            return nil
        }
        return qtValue
    }

    private static func qtWrite(_ qtValue: String) {
        let qtData = Data(qtValue.utf8)
        let qtQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: qtService,
            kSecAttrAccount as String: qtAccount
        ]
        SecItemDelete(qtQuery as CFDictionary)
        var qtAttributes = qtQuery
        qtAttributes[kSecValueData as String] = qtData
        qtAttributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(qtAttributes as CFDictionary, nil)
    }
}
