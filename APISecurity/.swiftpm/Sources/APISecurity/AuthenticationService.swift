//
//  AuthenticationService.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

import Foundation
import SecurityContracts

public protocol Authenticating: Sendable {
    func signIn(email: String, password: String) async throws -> TokenPair
    func refresh(using refreshToken: String) async throws -> TokenPair
    func revoke(refreshToken: String) async throws
}

//---------------------------------------------------------------------------------
// Calls the auth endpoints. Give it a client that does not add tokens:
// an authenticated one would wait on the refresh that this type performs.
//-----------------------------------------------------------------------------------



//public struct AuthenticationService: Authenticating {
//    private let baseURL: URL
//    private let client: any SecurityHTTPClient
//
//    public init(baseURL: URL, client: any SecurityHTTPClient) {
//        self.baseURL = baseURL
//        self.client = client
//    }
//
//    public func signIn(email: String, password: String) async throws -> TokenPair {
//        try await requestTokens(
//            path: "auth/login",
//            body: ["email": email, "password": password],
//            rejection: .invalidCredentials
//        )
//    }
//
//    public func refresh(using refreshToken: String) async throws -> TokenPair {
//        try await requestTokens(
//            path: "auth/refresh",
//            body: ["refresh_token": refreshToken],
//            rejection: .sessionExpired
//        )
//    }
//
//    private struct TokenResponse: Decodable {
//        let accessToken: String
//        let refreshToken: String
//        let expiresIn: TimeInterval
//    }
//
//
//    
//    private func requestTokens(
//        path: String,
//        body: [String: String],
//        rejection: AuthError
//    ) async throws -> TokenPair {
//
//        let request = try makeRequest(path: path, body: body)
//
//        let (data, response) = try await client.send(request)
//
//        try validateResponse(
//            statusCode: response.statusCode,
//            rejection: rejection
//        )
//
//        return try decodeTokens(from: data)
//    }
//    
//    private func makeRequest(
//        path: String,
//        body: [String: String]
//    ) throws -> URLRequest {
//        
//        let url: URL
//        
//        if #available(iOS 16.0, macOS 13.0, *) {
//            url = baseURL.appending(path: path)
//        }
//        else {
//            url = baseURL.appendingPathComponent(path)
//        }
//        
//        var request = URLRequest(url: url)
//        
//        request.httpMethod = "POST"
//        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
//        request.httpBody = try JSONEncoder().encode(body)
//        
//        return request
//    }
//    
//    private func validateResponse(
//        statusCode: Int,
//        rejection: AuthError
//    ) throws {
//
//        switch statusCode {
//        case 200..<300:
//            return
//
//        case 400, 401:
//            throw rejection
//
//        default:
//            throw AuthError.server(statusCode: statusCode)
//        }
//    }
//    
//    private func decodeTokens(from data: Data) throws -> TokenPair {
//
//        let decoder = JSONDecoder()
//        decoder.keyDecodingStrategy = .convertFromSnakeCase
//
//        guard let tokens = try? decoder.decode(TokenResponse.self, from: data) else {
//            throw AuthError.invalidResponse
//        }
//
//        return TokenPair(
//            accessToken: tokens.accessToken,
//            refreshToken: tokens.refreshToken,
//            expiresAt: Date.now.addingTimeInterval(tokens.expiresIn)
//        )
//    }
//}


//    private func requestTokens(
//        path: String, body: [String: String], rejection: AuthError
//    ) async throws -> TokenPair {
//        var request = URLRequest(url: baseURL.appending(path: path))
//        request.httpMethod = "POST"
//        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
//        request.httpBody = try JSONEncoder().encode(body)
//
//        let (data, response) = try await client.send(request)
//        switch response.statusCode {
//        case 200..<300: break
//        case 400, 401: throw rejection
//        default: throw AuthError.server(statusCode: response.statusCode)
//        }
//
//        let decoder = JSONDecoder()
//        decoder.keyDecodingStrategy = .convertFromSnakeCase
//        guard let tokens = try? decoder.decode(TokenResponse.self, from: data) else {
//            throw AuthError.invalidResponse
//        }
//        return TokenPair(
//            accessToken: tokens.accessToken,
//            refreshToken: tokens.refreshToken,
//            expiresAt: Date.now.addingTimeInterval(tokens.expiresIn)
//        )
//    }
