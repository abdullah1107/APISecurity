//
//  AuthTokens.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

public enum AuthError: Error, Equatable, Sendable {
    case notAuthenticated
    case invalidCredentials
    case sessionExpired
    case invalidResponse
    case server(statusCode: Int)
    case keychain(status: Int32)
}
