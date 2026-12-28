//
//  SessionManaging.swift
//  APISecurity
//
//  Created by Muhammad Mamun on 12/27/26.
//

// lets login scree start and end a session without seeing any tokens
public protocol SessionManaging: Sendable {
    func signIn(email: String, password: String) async throws
    func signOut() async throws
}
