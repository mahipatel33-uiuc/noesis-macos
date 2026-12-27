import Foundation
import CryptoKit
import Security

enum Vault {
    static let header = Data("NOESIS-AES1".utf8)
    static func protect(_ data:Data,key:SymmetricKey) throws -> Data {
        guard let bytes = try AES.GCM.seal(data,using:key).combined else { throw StorageIssue("Cannot encrypt library.") }
        return header+bytes
    }
    static func open(_ data:Data,key:SymmetricKey) throws -> Data {
        let box = try AES.GCM.SealedBox(combined:data.dropFirst(header.count))
        return try AES.GCM.open(box,using:key)
    }
    static func key(create:Bool) throws -> SymmetricKey {
        let query:[String:Any] = [
            kSecClass as String:kSecClassGenericPassword,
            kSecAttrService as String:"local.noesis.study",
            kSecAttrAccount as String:"library-v1"
        ]
        var search = query
        search[kSecReturnData as String] = true
        var result:CFTypeRef?
        let status = SecItemCopyMatching(search as CFDictionary,&result)
        if status == errSecSuccess,let data = result as? Data,data.count == 32 { return SymmetricKey(data:data) }
        guard create && status == errSecItemNotFound else {
            throw StorageIssue("Unlock the original login Keychain to access your protected NOESIS library.")
        }
        let new = SymmetricKey(size:.bits256)
        var attributes = query
        attributes[kSecValueData as String] = new.withUnsafeBytes{Data($0)}
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        guard SecItemAdd(attributes as CFDictionary,nil) == errSecSuccess else {
            throw StorageIssue("Keychain could not save the library key. The library is unchanged.")
        }
        return new
    }
}
