//
//  AuthTokens.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

//public enum AuthError: Error, Equatable, Sendable {
//    case notAuthenticated
//    case invalidCredentials
//    case sessionExpired
//    case invalidResponse
//    case server(statusCode: Int)
//    case keychain(status: Int32)
//}
import Foundation

public enum AuthError: Error, Equatable, Sendable {
    case notAuthenticated
    case invalidCredentials
    case sessionExpired
    case keychain(status: Int32)
}

extension AuthError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .notAuthenticated: "Please sign in."
        case .invalidCredentials: "The email or password is incorrect."
        case .sessionExpired: "Your session has ended. Please sign in again."
        case .keychain: "Your sign-in could not be read or saved on this device. Try again."
        }
    }
}
