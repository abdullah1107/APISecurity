//
//  PinnedTrustEvaluator.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

import Foundation
import Security
import SecurityContracts

/// Runs normal system validtion first, then every pin rule for the host
/// Fails closed: a host without rules is rejected
///
public struct PinnedTrustEvaluator: ServerTrustEvaluating {
    
    private let validators: [String: [any PinValidator]]
    
    public init(validators: [String: [any PinValidator]]){
        self.validators = Dictionary(
            validators.map { ($0.key.lowercased(), $0.value) },
            uniquingKeysWith: +
        )
    }
    
    public func isTrusted(_ trust: SecTrust, host: String) -> Bool {
        guard let rules = validators[host.lowercased()], !rules.isEmpty else { return false }

        let policy = SecPolicyCreateSSL(true, host as CFString)
        guard
            SecTrustSetPolicies(trust, policy) == errSecSuccess,
            SecTrustEvaluateWithError(trust, nil),
            let chain = SecTrustCopyCertificateChain(trust) as? [SecCertificate]
        else { return false }

        return rules.allSatisfy { $0.matches(chain) }
    }
}
