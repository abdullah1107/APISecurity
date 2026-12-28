//
//  KeychainStore.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

import Foundation
import Security

public struct TokenPair: Codable, Equatable, Sendable {
    
    public let accessToken: String
    public let refreshToken: String
    public let expiresAt: Date
    
    public init(accessToken: String, refreshToken: String, expiresAt: Date) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
    }
}

public protocol TokenStore: Sendable {
    func load() throws -> TokenPair?
    func save(_ token: TokenPair) throws
    func clear() throws
}


public struct KeychainStore: TokenStore {
    
    private let service: String
    private let account: String
    
    public init(service: String, account: String = "auth-token"){
        self.service = service
        self.account = account
    }
    
    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
    
    // implementation of protocol
    public func load() throws -> TokenPair? {
        
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else {
            throw AuthError.keychain(status: status)
        }
        return try JSONDecoder().decode(TokenPair.self, from: data)
    }
    
    public func save(_ tokens: TokenPair) throws {
        let attributes: [String: Any] = [
            kSecValueData as String: try JSONEncoder().encode(tokens),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        var status = SecItemUpdate(baseQuery as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            let item = baseQuery.merging(attributes) { _, new in new }
            status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw AuthError.keychain(status: status) }
    }
    
    public func clear() throws {
        let status = SecItemDelete(baseQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw AuthError.keychain(status: status)
        }
    }
}

