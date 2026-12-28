//
//  AuthTokens.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//
//import Foundation

//public struct AuthTokens: Codable, Equatable, Sendable {
//    
//    public var accessToken: String
//    /// Nil when the server does not support refreshing.
//    public var refreshToken: String?
//    /// Nil when the server did not say; the token is then used until it is rejected.
//    public var expiresAt: Date?
//
//    public init(accessToken: String, refreshToken: String?, expiresAt: Date?) {
//        self.accessToken = accessToken
//        self.refreshToken = refreshToken
//        self.expiresAt = expiresAt
//    }
//
//    func expires(within interval: TimeInterval) -> Bool {
//        guard let expiresAt else { return false }
//        return expiresAt.timeIntervalSinceNow <= interval
//    }
//}

/// Keeps token values out of logs and debugger output.
//extension AuthTokens: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
//    public var description: String { "AuthTokens(redacted)" }
//    public var debugDescription: String { description }
//    public var customMirror: Mirror { Mirror(self, children: [:]) }
//}
