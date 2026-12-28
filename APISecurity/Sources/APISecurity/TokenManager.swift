//
//  TokenManager.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

// MARK: - Ownes the session and decided when to referesh
// IT is and actor so simultaneous callers share one refresh

import Foundation
import Security
import SecurityContracts


public actor TokenManager: TokenProvider, SessionManaging{
    private let store: any TokenStore
    private let authentication: any Authenticating
    private let expiryLeeway: TimeInterval
    
    private var cached: TokenPair?
    private var refreshTask: Task<String, any Error>?
    private var sessionID = UUID()
    
    
    public init(
        store: any TokenStore,
        authentication: any Authenticating,
        expiryLeeway: TimeInterval = 30
    ) {
        self.store = store
        self.authentication = authentication
        self.expiryLeeway = expiryLeeway
    }
    
    
    public func signIn(email: String, password: String) async throws {
        let tokens = try await authentication.signIn(email: email, password: password)
        resetSession()
        try store.save(tokens)
        cached = tokens
    }

    /// True when tokens are saved. The server may still have ended the session.
    public func hasSession() -> Bool {
        (try? currentTokens()) != nil
    }
    
    public func signOut() throws {
        let tokens = try? currentTokens()
        resetSession()
        // Not awaited, so signing out is instant and works offline.
        if let tokens {
            Task { [authentication] in
                try? await authentication.revoke(refreshToken: tokens.refreshToken)
            }
        }
        try store.clear()
    }
    
    
    // MARK: - Protocol implementation
    public func accessToken() async throws -> String {
        let tokens = try currentTokens()
        if tokens.expiresAt.timeIntervalSinceNow > expiryLeeway {
            return tokens.accessToken
        }
        return try await refresh(tokens)
    }
    
    public func refreshedToken(replacing rejectedToken: String) async throws -> String {
        let tokens = try currentTokens()
        // Another request already replaced the rejected token.
        guard tokens.accessToken == rejectedToken else { return try await accessToken() }
        return try await refresh(tokens)
    }
    
    
    private func currentTokens() throws -> TokenPair {
        if let cached { return cached }
        guard let stored = try store.load() else { throw AuthError.notAuthenticated }
        cached = stored
        return stored
    }
    
    private func refresh(_ tokens: TokenPair) async throws -> String {
        if let refreshTask { return try await refreshTask.value }
        let id = sessionID
        let task = Task { try await performRefresh(tokens, sessionID: id) }
        refreshTask = task
        return try await task.value
    }
    
    private func performRefresh(_ tokens: TokenPair, sessionID id: UUID) async throws -> String {
        defer { if id == sessionID { refreshTask = nil } }
        do {
            let fresh = try await authentication.refresh(using: tokens.refreshToken)
            guard id == sessionID else { throw AuthError.notAuthenticated }
            cached = fresh
            try store.save(fresh)
            return fresh.accessToken
        } catch AuthError.sessionExpired where id == sessionID {
            resetSession()
            try? store.clear()
            throw AuthError.sessionExpired
        }
    }
    
    private func resetSession() {
        sessionID = UUID()
        refreshTask?.cancel()
        refreshTask = nil
        cached = nil
    }
    
    
}

