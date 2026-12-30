//
//  BiometricAuthenticating.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

/// Asks the user to prove their identity with Face ID, Touch ID or Optic ID.
public protocol BiometricAuthenticating: Sendable {
    /// Returns true only when the biometric check succeeds.
    /// Cancelled, failed, locked out and unavailable all return false.
    /// `reason` is shown to the user and must not be empty.
    func authenticate(reason: String) async -> Bool
}
