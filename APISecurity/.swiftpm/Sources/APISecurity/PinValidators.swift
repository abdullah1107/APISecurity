import CryptoKit
import Foundation
import Security

/// One pinning rule. Add a new conforming type to support another kind of pin.
public protocol PinValidator: Sendable {
    /// `chain` has already passed system validation, leaf certificate first.
    func matches(_ chain: [SecCertificate]) -> Bool
}

/// Pins the whole certificate: base64 SHA-256 of its DER encoding.
/// Every certificate renewal changes this value.
public struct CertificatePinValidator: PinValidator {
    private let hashes: Set<String>

    public init(hashes: Set<String>) {
        self.hashes = hashes
    }

    public func matches(_ chain: [SecCertificate]) -> Bool {
        chain.contains { certificate in
            hashes.contains(sha256Base64(SecCertificateCopyData(certificate) as Data))
        }
    }
}

/// Pins the public key: base64 SHA-256 of its SubjectPublicKeyInfo.
/// The value survives a renewal that reuses the same key.
public struct PublicKeyPinValidator: PinValidator {
    private let hashes: Set<String>

    public init(hashes: Set<String>) {
        self.hashes = hashes
    }

    public func matches(_ chain: [SecCertificate]) -> Bool {
        chain.contains { certificate in
            guard let info = Self.subjectPublicKeyInfo(of: certificate) else { return false }
            return hashes.contains(sha256Base64(info))
        }
    }

    /// Apple returns the raw key only, so the ASN.1 header must be put back
    /// for the hash to match what OpenSSL and other tools produce.
    private static func subjectPublicKeyInfo(of certificate: SecCertificate) -> Data? {
        guard
            let key = SecCertificateCopyKey(certificate),
            let raw = SecKeyCopyExternalRepresentation(key, nil) as Data?,
            let attributes = SecKeyCopyAttributes(key) as? [CFString: Any],
            let type = attributes[kSecAttrKeyType] as? String,
            let size = attributes[kSecAttrKeySizeInBits] as? Int,
            let header = asn1Header(type: type, size: size)
        else { return nil }
        return Data(header) + raw
    }

    private static func asn1Header(type: String, size: Int) -> [UInt8]? {
        let rsa = kSecAttrKeyTypeRSA as String
        let ec = kSecAttrKeyTypeECSECPrimeRandom as String
        let rsaID: [UInt8] = [
            0x30, 0x0d, 0x06, 0x09, 0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x01, 0x01, 0x05, 0x00,
        ]
        let ecID: [UInt8] = [0x06, 0x07, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x02, 0x01]

        switch (type, size) {
        case (rsa, 2048):
            return [0x30, 0x82, 0x01, 0x22] + rsaID + [0x03, 0x82, 0x01, 0x0f, 0x00]
        case (rsa, 3072):
            return [0x30, 0x82, 0x01, 0xa2] + rsaID + [0x03, 0x82, 0x01, 0x8f, 0x00]
        case (rsa, 4096):
            return [0x30, 0x82, 0x02, 0x22] + rsaID + [0x03, 0x82, 0x02, 0x0f, 0x00]
        case (ec, 256):
            return [0x30, 0x59, 0x30, 0x13] + ecID
                + [0x06, 0x08, 0x2a, 0x86, 0x48, 0xce, 0x3d, 0x03, 0x01, 0x07, 0x03, 0x42, 0x00]
        case (ec, 384):
            return [0x30, 0x76, 0x30, 0x10] + ecID
                + [0x06, 0x05, 0x2b, 0x81, 0x04, 0x00, 0x22, 0x03, 0x62, 0x00]
        case (ec, 521):
            return [0x30, 0x81, 0x9b, 0x30, 0x10] + ecID
                + [0x06, 0x05, 0x2b, 0x81, 0x04, 0x00, 0x23, 0x03, 0x81, 0x86, 0x00]
        default:
            return nil
        }
    }
}

private func sha256Base64(_ data: Data) -> String {
    Data(SHA256.hash(data: data)).base64EncodedString()
}
