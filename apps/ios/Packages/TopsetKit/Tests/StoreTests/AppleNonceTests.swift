import Store
import Testing

@Suite("Apple nonce")
struct AppleNonceTests {
    @Test("each request gets its own nonce")
    func fresh() {
        #expect(AppleNonce().raw != AppleNonce().raw)
    }

    @Test("Apple gets the SHA-256 of the raw value, in hex")
    func hashed() {
        let nonce = AppleNonce()
        #expect(nonce.hashed.count == 64)
        #expect(nonce.hashed.allSatisfy { $0.isHexDigit && !$0.isUppercase })
    }
}
