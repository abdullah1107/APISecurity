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
    
    // Follows a redirect only to the same host over HTTPS, so a token cannot leak elsewhere.
    public func urlSession(_ session: URLSession,
                           task: URLSessionTask,
                           willPerformHTTPRedirection response: HTTPURLResponse,
                           newRequest request: URLRequest,
                           completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ){
        completionHandler(Self.allowsRedirect(from: response.url, to: request.url) ? request : nil)
    }

    static func allowsRedirect(from source: URL?, to target: URL?) -> Bool {
        guard let source, let target, let host = source.host else { return false }
        return target.scheme?.lowercased() == "https"
            && target.host?.lowercased() == host.lowercased()
            && target.port == source.port
    }
    
    
}
