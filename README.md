# APISecurity

A Swift package that helps an app talk to its server API securely.

| Module | Contains | Who imports it |
|---|---|---|
| `SecurityContracts` | Protocols only | Feature and client code |
| `APISecurity` | Implementations | The app's composition root |

## How the client and server trust each other

There are two questions to answer on every request:

1. **Is this the real server?** The client checks the TLS certificate and its pin.
2. **Is this a real user?** The server checks the access token.

```mermaid
flowchart LR
    subgraph Device["User's device"]
        UI["Feature code"]
        Bio["BiometricAuthenticator<br/>Face ID / Touch ID"]
        HTTP["AuthenticatedHTTPClient<br/>adds Bearer token"]
        TM["TokenManager<br/>refreshes tokens"]
        KC[("KeychainStore")]
        Session["URLSession client<br/>supplied by the app"]
        Pin["ServerTrustSessionDelegate<br/>+ PinnedTrustEvaluator"]
    end
    API["Server API<br/>validates token"]

    UI -.->|"local check, optional"| Bio
    UI -->|request| HTTP
    HTTP -->|needs token| TM
    TM <--> KC
    HTTP --> Session
    Session -->|"who is this server?"| Pin
    Session <==>|"HTTPS + pinned certificate"| API
```

## Checking the server

This runs during the TLS handshake, before any request data or token is sent.
Every failure closes the connection.

```mermaid
flowchart TD
    A["Server presents certificate"] --> B{"Pin rules exist<br/>for this host?"}
    B -->|No| X["Cancel connection"]
    B -->|Yes| C{"System trusts the chain<br/>and the host name?"}
    C -->|No| X
    C -->|Yes| D{"Every pin rule matches?"}
    D -->|No| X
    D -->|Yes| E["Connection trusted"]
```

| Pin type | Pins | When the certificate renews |
|---|---|---|
| `PublicKeyPinValidator` (recommended) | The public key | Still works if the key is reused |
| `CertificatePinValidator` | The whole certificate | Always needs a new pin |

Ship a backup pin in the same `hashes` set. Without one, an unplanned key change
locks every installed app out until users update. Hashes inside one validator are
alternatives, but if you add several validators for a host, all of them must match.

## Sending a request

```mermaid
sequenceDiagram
    participant F as Feature code
    participant H as AuthenticatedHTTPClient
    participant T as TokenManager
    participant S as Server API

    F->>H: send(request)
    H->>T: accessToken()
    opt Token expires within 30 seconds
        T->>S: POST auth/refresh
        S-->>T: New tokens, saved to Keychain
    end
    T-->>H: Access token
    H->>S: Request + Authorization: Bearer token
    alt Token accepted
        S-->>H: Response
    else 401 Unauthorized
        H->>T: refreshedToken(replacing: token)
        T->>S: POST auth/refresh
        S-->>T: New tokens, saved to Keychain
        T-->>H: New access token
        H->>S: Retry once
        S-->>H: Response
    end
    H-->>F: Data + HTTPURLResponse
```

Requests that need a refresh at the same time share one. If the server rejects the
refresh token, the session is cleared and `AuthError.sessionExpired` is thrown.

## Security options

| Method | Protects against | Status |
|---|---|---|
| HTTPS / TLS | Reading or changing traffic | Provided by the system; use `https` URLs |
| Certificate or public key pinning | Fake but system-trusted certificates | Included |
| Bearer token with refresh | Unauthenticated requests | Included |
| Keychain storage | Other apps reading tokens | Included |
| Biometric check | Someone else using an unlocked phone | Included, as a local check only |
| Biometric-protected Keychain item | Bypassing the local biometric check | Not included |
| OAuth 2.0 with PKCE | Handling passwords in the app, stolen login codes | Not included, needs server support |
| Passkeys | Phishing and password reuse | Not included, needs server support |
| App Attest | Modified apps and scripts posing as the app | Not included, needs server support |
| Mutual TLS | Clients without an issued certificate | Not included, needs server support |
| Request signing with nonce and timestamp | Replayed or altered requests | Not included, needs server support |
| DPoP (sender-constrained tokens) | Use of a stolen token on another device | Not included, needs server support |

**Suggested baseline:** HTTPS, public key pinning, short-lived tokens and Keychain storage.
For payments or other sensitive data, add App Attest and a biometric-protected Keychain item.

The server must still check the token and the user's permissions on every request.
Nothing on the client replaces that. Never put API secrets in the app, because they
can be extracted from it.

## Setup

The package does not include a `URLSession` client, so the app supplies one:

```swift
import APISecurity
import Foundation

struct URLSessionHTTPClient: SecurityHTTPClient {
    let session: URLSession

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AuthError.invalidResponse }
        return (data, http)
    }
}
```

Then connect the parts in the composition root:

```swift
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
let plainClient = URLSessionHTTPClient(session: session)

let tokenManager = TokenManager(
    store: KeychainStore(service: "com.example.app"),
    // Must be the plain client. An authenticated one would wait on its own refresh.
    authentication: AuthenticationService(
        baseURL: URL(string: "https://api.example.com")!,
        client: plainClient
    )
)
let client = AuthenticatedHTTPClient(base: plainClient, tokenProvider: tokenManager)
```

`AuthenticatedHTTPClient` adds the token to whatever URL it is given, so only use it
for your own API.

To use Face ID, add `NSFaceIDUsageDescription` to the app's `Info.plist`.

## Known gaps

- `KeychainStore.load()` throws a keychain error when nothing is saved. A signed-out user
  therefore gets `AuthError.keychain` instead of `AuthError.notAuthenticated`.
- `SecurityHTTPClient` is in `APISecurity`, so feature code that sends requests cannot
  yet depend on `SecurityContracts` alone.
- `signOut()` clears tokens on the device only. It does not revoke them on the server.
