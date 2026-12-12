import CryptoKit
import Foundation

/// The nonce for one Sign in with Apple request: Apple gets its SHA-256 and
/// writes that into the identity token; Supabase gets the raw value and checks
/// the two match, so a stolen identity token can't be replayed.
public struct AppleNonce: Sendable, Equatable {
    /// Sent to Supabase with the identity token.
    public let raw: String

    public init() {
        var generator = SystemRandomNumberGenerator()
        let bytes = (0..<32).map { _ in UInt8.random(in: .min ... .max, using: &generator) }
        raw = Data(bytes).base64EncodedString()
    }

    /// Set as the Apple request's nonce: SHA-256 of the raw value, in hex.
    public var hashed: String {
        SHA256.hash(data: Data(raw.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
