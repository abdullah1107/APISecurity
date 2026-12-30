# APISecurity

A Swift package that signs users in, keeps their tokens safe, and makes sure your app
is talking to your real server.

| It gives you | Type |
|---|---|
| Sign in, sign out and automatic token refresh | `TokenManager` |
| Token storage in the iOS Keychain | `KeychainStore` |
| Certificate and public key pinning | `PinnedTrustEvaluator`, `ServerTrustSessionDelegate` |
| Face ID and Touch ID | `BiometricAuthenticator` |

**Contents:** [Install](#install) · [How it fits together](#how-it-fits-together) ·
[Use it in your app](#use-it-in-your-app) · [Working flow](#working-flow) ·
[Face ID](#face-id-and-touch-id) · [Errors](#errors) ·
[Troubleshooting](#troubleshooting) · [Known gaps](#known-gaps)

## Install

Requires iOS 16 or later and Swift 6.4 or later (Xcode 27).

### In an Xcode app

1. Choose **File > Add Package Dependencies...**
2. Paste `https://github.com/abdullah1107/APISecurity`
3. Set the rule to **Up to Next Major Version**, from `1.0.3`.
4. Add both `APISecurity` and `SecurityContracts` to your app target.

### In another Swift package

```swift
dependencies: [
    .package(url: "https://github.com/abdullah1107/APISecurity", from: "1.0.3")
],
targets: [
    .target(
        name: "MyFeature",
        dependencies: [
            .product(name: "APISecurity", package: "APISecurity"),
            .product(name: "SecurityContracts", package: "APISecurity")
        ]
    )
]
```

> Versions `1.0.0` to `1.0.2` cannot be installed. Use `1.0.3` or later.

### Which module to import

| Module | Contains | Import it in |
|---|---|---|
| `SecurityContracts` | Protocols and `AuthError` | Screens and features |
| `APISecurity` | The working types | The place where your app sets things up |

## How it fits together

Your app supplies the two parts that depend on your server: the login calls and the
HTTP client. The package does the rest.

```mermaid
flowchart TB
    subgraph App["Your app"]
        UI["Screens"]
        Client["AuthorizedClient<br/>adds the token to requests"]
        Auth["AuthAPI<br/>login, refresh, logout calls"]
    end
    subgraph Package["APISecurity package"]
        Bio["BiometricAuthenticator"]
        TM["TokenManager"]
        KC["KeychainStore"]
        Pin["ServerTrustSessionDelegate<br/>and PinnedTrustEvaluator"]
    end
    Keychain[("iOS Keychain")]
    Session["URLSession"]
    Server["Your server"]

    UI -->|"sign in, sign out"| TM
    UI -->|"send request"| Client
    UI -.->|"optional check"| Bio
    Client -->|"get token"| TM
    TM -->|"get new tokens"| Auth
    TM --> KC
    KC --> Keychain
    Client --> Session
    Auth --> Session
    Session -->|"check certificate"| Pin
    Session ==>|"HTTPS"| Server
```

## Use it in your app

### Step 1. Call your login endpoints

`TokenManager` needs a type that knows your server. Change the paths and field names
to match yours.

```swift
import APISecurity
import Foundation
import SecurityContracts

nonisolated struct AuthAPI: Authenticating {
    let baseURL: URL
    let session: URLSession

    func signIn(email: String, password: String) async throws -> TokenPair {
        let data = try await post(
            "auth/login", ["email": email, "password": password], rejection: .invalidCredentials
        )
        return try tokens(from: data)
    }

    func refresh(using refreshToken: String) async throws -> TokenPair {
        let data = try await post(
            "auth/refresh", ["refresh_token": refreshToken], rejection: .sessionExpired
        )
        return try tokens(from: data)
    }

    func revoke(refreshToken: String) async throws {
        _ = try await post(
            "auth/logout", ["refresh_token": refreshToken], rejection: .sessionExpired
        )
    }

    private func post(
        _ path: String, _ body: [String: String], rejection: AuthError
    ) async throws -> Data {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await session.data(for: request)
        switch (response as? HTTPURLResponse)?.statusCode ?? 0 {
        case 200..<300: return data
        case 400, 401: throw rejection
        default: throw URLError(.badServerResponse)
        }
    }

    // Expects {"access_token": "...", "refresh_token": "...", "expires_in": 3600}
    private func tokens(from data: Data) throws -> TokenPair {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(TokenResponse.self, from: data)
        return TokenPair(
            accessToken: response.accessToken,
            refreshToken: response.refreshToken,
            expiresAt: Date().addingTimeInterval(response.expiresIn)
        )
    }
}

nonisolated private struct TokenResponse: Decodable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: TimeInterval
}
```

<details>
<summary><b>No server yet?</b> Use this fake login while you build your screens.</summary>

Pass `FakeAuthAPI()` to `TokenManager` in Step 3 instead of `AuthAPI(...)`.
Do not ship it.

```swift
import APISecurity
import Foundation
import SecurityContracts

nonisolated struct FakeAuthAPI: Authenticating {
    func signIn(email: String, password: String) async throws -> TokenPair {
        guard email == "demo", password == "demo1234" else {
            throw AuthError.invalidCredentials
        }
        return makeTokens()
    }

    func refresh(using refreshToken: String) async throws -> TokenPair { makeTokens() }

    func revoke(refreshToken: String) async throws {}

    private func makeTokens() -> TokenPair {
        TokenPair(
            accessToken: UUID().uuidString,
            refreshToken: UUID().uuidString,
            expiresAt: Date().addingTimeInterval(3600)
        )
    }
}
```

</details>

### Step 2. Add the token to your requests

If the server answers 401, this gets a new token and tries once more. It sends the
token to any URL you give it, so use it only for your own API.

```swift
import Foundation
import SecurityContracts

nonisolated struct AuthorizedClient: Sendable {
    let session: URLSession
    let tokens: any TokenProvider

    func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        let token = try await tokens.accessToken()
        let result = try await session.data(for: authorized(request, token))
        guard (result.1 as? HTTPURLResponse)?.statusCode == 401 else { return result }

        let newToken = try await tokens.refreshedToken(replacing: token)
        return try await session.data(for: authorized(request, newToken))
    }

    private func authorized(_ request: URLRequest, _ token: String) -> URLRequest {
        var request = request
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }
}
```

### Step 3. Connect everything once

Replace the host, the pins and the service name. Create this one time and share it,
so that all requests use the same `TokenManager`.

```swift
import APISecurity
import Foundation

struct AppSecurity {
    let tokens: TokenManager
    let client: AuthorizedClient

    init() {
        let evaluator = PinnedTrustEvaluator(validators: [
            "api.example.com": [
                PublicKeyPinValidator(hashes: ["<current key pin>", "<backup key pin>"])
            ]
        ])
        let session = URLSession(
            configuration: .ephemeral,
            delegate: ServerTrustSessionDelegate(evaluator: evaluator),
            delegateQueue: nil
        )
        tokens = TokenManager(
            store: KeychainStore(service: "com.example.myapp"),
            authentication: AuthAPI(
                baseURL: URL(string: "https://api.example.com")!,
                session: session
            )
        )
        client = AuthorizedClient(session: session, tokens: tokens)
    }
}

let security = AppSecurity()
```

To get the pin for your server's current key, run this in Terminal with your own host:

```bash
HOST=api.example.com
openssl s_client -connect $HOST:443 -servername $HOST </dev/null 2>/dev/null \
  | openssl x509 -pubkey -noout \
  | openssl pkey -pubin -outform der \
  | openssl dgst -sha256 -binary | base64
```

Always ship a second pin for a backup key. If your server's key changes and the app has
no matching pin, the app cannot connect until users update it.

### Step 4. Use it

```swift
// When the app opens: show the home screen or the login screen?
let isSignedIn = await security.tokens.hasSession()

// Login screen
try await security.tokens.signIn(email: email, password: password)

// Any request to your API
let request = URLRequest(url: URL(string: "https://api.example.com/products")!)
let (data, response) = try await security.client.send(request)

// Sign out
try await security.tokens.signOut()
```

## Working flow

### From opening the app to signing out

```mermaid
flowchart TD
    A(["App opens"]) --> B{"hasSession()?<br/>Tokens in Keychain?"}
    B -->|Yes| H["Home screen"]
    B -->|No| C["Login screen"]
    C --> D["signIn(email, password)"]
    D --> E{"Server accepts?"}
    E -->|No| F["Show AuthError<br/>invalidCredentials"]
    F --> C
    E -->|Yes| G["Save tokens<br/>in Keychain"]
    G --> H
    H --> I["Send API requests"]
    I --> J{"Session still valid?"}
    J -->|Yes| H
    J -->|"No: sessionExpired"| K["Tokens cleared"]
    K --> C
    H --> L["signOut()"]
    L --> K
```

### One API request

```mermaid
sequenceDiagram
    participant S as Your screen
    participant C as AuthorizedClient
    participant T as TokenManager
    participant A as Your server

    S->>C: send(request)
    C->>T: accessToken()
    opt Token expires within 30 seconds
        T->>A: Refresh
        A-->>T: New tokens, saved to Keychain
    end
    T-->>C: Access token
    C->>A: Request with Bearer token
    alt Accepted
        A-->>C: Response
    else 401 Unauthorized
        C->>T: refreshedToken(replacing: token)
        T->>A: Refresh
        A-->>T: New tokens, saved to Keychain
        T-->>C: New access token
        C->>A: Same request, one more time
        A-->>C: Response
    end
    C-->>S: Data and response
```

If several requests need a new token at the same moment, they share one refresh.

### Checking the server

This happens while connecting, before any token or data is sent.

```mermaid
flowchart TD
    A["Server sends its certificate"] --> B{"Pins set for this host?"}
    B -->|No| X["Connection cancelled"]
    B -->|Yes| C{"iOS trusts the certificate<br/>and the host name?"}
    C -->|No| X
    C -->|Yes| D{"Every pin rule matches?"}
    D -->|No| X
    D -->|Yes| E["Connection allowed"]
```

| Pin type | What it pins | When the certificate is renewed |
|---|---|---|
| `PublicKeyPinValidator` (recommended) | The public key | Still works if the key stays the same |
| `CertificatePinValidator` | The whole certificate | Always needs a new pin |

Hashes inside one validator are alternatives: any one can match. If you add several
validators for a host, all of them must match.

## Face ID and Touch ID

Add `NSFaceIDUsageDescription` to your app's Info settings first. Without it, iOS closes
the app when Face ID is used.

```swift
import APISecurity

let biometrics = BiometricAuthenticator(allowsPasscode: true)
let confirmed = await biometrics.authenticate(reason: "Confirm your payment")
```

`authenticate` returns `false` if the check fails, is cancelled or is unavailable. With
`allowsPasscode: false`, which is the default, only Face ID or Touch ID is accepted.
This is a check on the device only. Your server must still check every request.

## Errors

| `AuthError` | Meaning | What to do |
|---|---|---|
| `.notAuthenticated` | Nobody is signed in | Show the login screen |
| `.invalidCredentials` | Wrong email or password | Show the message, let the user try again |
| `.sessionExpired` | The server refused the refresh token | Show the login screen |
| `.keychain(status:)` | The Keychain could not be read or written | Show the message, let the user try again |

Each one has a message you can show through `error.localizedDescription`. Network
errors, such as `URLError`, come from your own `AuthAPI` and `AuthorizedClient`.

## Troubleshooting

| Problem | Fix |
|---|---|
| `No such module 'APISecurity'` | In your target's **General** tab, add `APISecurity` and `SecurityContracts` under **Frameworks, Libraries, and Embedded Content** |
| `Package.swift cannot be accessed` | You are on a version before `1.0.3`. Set the version to `1.0.3` or later |
| Xcode does not find a new version | Choose **File > Packages > Reset Package Caches** |
| Package needs a newer Swift tools version | Update Xcode to one with Swift 6.4 or later |
| Every request fails with `URLError.cancelled` | The pins do not match, or the host is not in the `validators` list |

