
//
//  AuthenticatedHTTPClient.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//


//import Foundation
//import SecurityContracts

/// Sends one request. Decorators add behaviour, such as authentication, around it.
//public protocol SecurityHTTPClient: Sendable {
//    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
//}

/// Adds the bearer token to every request. On a 401 it refreshes and retries once.
//public struct AuthenticatedHTTPClient: SecurityHTTPClient {
//    private let base: any SecurityHTTPClient
//    private let tokenProvider: any TokenProvider
//
//    public init(base: any SecurityHTTPClient, tokenProvider: any TokenProvider) {
//        self.base = base
//        self.tokenProvider = tokenProvider
//    }
//
//    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
//        let token = try await tokenProvider.accessToken()
//        let result = try await base.send(authorized(request, token: token))
//        guard result.1.statusCode == 401 else { return result }
//
//        let newToken = try await tokenProvider.refreshedToken(replacing: token)
//        return try await base.send(authorized(request, token: newToken))
//    }
//
//    private func authorized(_ request: URLRequest, token: String) -> URLRequest {
//        var request = request
//        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
//        return request
//    }
//}
