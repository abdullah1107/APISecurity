//
//  AppTrustChecking.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

/// Yes-or-no answers that decide the app's next step.
/// The server must still check every request.
public protocol AppTrustChecking: Sendable {
    /// On launch: true opens the app, false shows login.
    func hasSession() async -> Bool
    /// Before a sensitive step: true when signed in and the user has just confirmed it is them.
    /// `reason` is shown to the user.
    func isTrusted(reason: String) async -> Bool
}
