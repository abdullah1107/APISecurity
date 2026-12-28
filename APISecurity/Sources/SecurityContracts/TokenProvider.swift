//
//  TokenProvider.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

public protocol TokenProvider: Sendable {
    // return a usable access token, refreshing it if expired
    func accessToken() async throws -> String
    
    // call after server rejects with 401
    func refreshedToken(replacing rejectedToken: String)async throws -> String
}
