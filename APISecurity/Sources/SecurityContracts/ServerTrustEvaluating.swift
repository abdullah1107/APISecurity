//
//  ServerTrustEvaluating.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

import Security

/// Decides whether a server's TLS identity is acceptable for a host.
public protocol ServerTrustEvaluating: Sendable {
    func isTrusted(_ trust: SecTrust, host: String) -> Bool
}
