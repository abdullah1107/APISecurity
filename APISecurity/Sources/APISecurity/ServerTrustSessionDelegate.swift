//
//  ServerTrustSessionDelegate.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

import Foundation
import SecurityContracts


// MARK: - Connect URLSession TLS challenge to ServerTrust Evaluating

public final class ServerTrustSessionDelegate: NSObject, URLSessionDelegate {
    
    private let evaluator: any ServerTrustEvaluating
    
    public init(evaluator: any ServerTrustEvaluating){
        self.evaluator = evaluator
    }
    
    public func urlSession(_ session: URLSession,
                           didReceive challenge: URLAuthenticationChallenge,
                           completionHandler: @escaping @Sendable(
                            URLSession.AuthChallengeDisposition, URLCredential?
                           )-> Void
    ){
        let space = challenge.protectionSpace
        guard space.authenticationMethod == NSURLAuthenticationMethodServerTrust else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        
        guard let trust = space.serverTrust, evaluator.isTrusted(trust, host: space.host) else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        completionHandler(.useCredential, URLCredential(trust: trust))
    }
    
    
}
