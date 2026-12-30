//
//  BiometricAuthenticator.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

import Foundation
import LocalAuthentication
import SecurityContracts

/// Runs the system biometric check. There is no passcode fallback.
/// On iOS the app must declare NSFaceIDUsageDescription in its Info.plist.
public struct BiometricAuthenticator: BiometricAuthenticating {
    
    private let allowsPasscode: Bool
    /// With `allowsPasscode`, people who cannot use Face ID or Touch ID can enter the device passcode.
    public init(allowsPasscode: Bool = false) {
        self.allowsPasscode = allowsPasscode
    }

    public func authenticate(reason: String) async -> Bool {
        // The system raises an exception for an empty reason.
        guard !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        
        // A new context each time, so an earlier success is never reused.
        let context = LAContext()
        if !allowsPasscode { context.localizedFallbackTitle = "" } // Hides the fallback button.
        
        let policy: LAPolicy = allowsPasscode ? .deviceOwnerAuthentication : .deviceOwnerAuthenticationWithBiometrics
        guard context.canEvaluatePolicy(policy, error: nil) else { return false }
        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(policy, localizedReason: reason) { success, _ in
                continuation.resume(returning: success)
            }
        }
    }
}
