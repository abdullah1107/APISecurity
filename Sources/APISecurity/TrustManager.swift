//
//  TrustManager.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/31/26.
//

import Foundation
import SecurityContracts

public struct TrustManager: AppTrustChecking {
    
    private let tokens: TokenManager
    private let biometrics: any BiometricAuthenticating
    
    
    public init(tokens: TokenManager,
                biometrics: any BiometricAuthenticating) {
        self.tokens = tokens
        self.biometrics = biometrics
    }
    
    public func hasSession() async -> Bool {
        await tokens.hasSession()
    }
    
    public func isTrusted(reason: String) async -> Bool {
        guard await tokens.hasSession() else { return false }
        return await biometrics.authenticate(reason: reason)
    }
}

