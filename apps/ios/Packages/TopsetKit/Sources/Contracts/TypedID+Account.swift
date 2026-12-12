import Foundation

extension TypedID where Kind == AthleteKind {
    /// The lifter's id for a Supabase account: the account's UUID, all 128
    /// bits, written as 26 characters of Crockford base32 after "ath_". The
    /// server derives the same id from the same UUID, so the phone and the API
    /// agree without a lookup table. Nil when `accountID` isn't a UUID.
    public init?(accountID: String) {
        guard let uuid = UUID(uuidString: accountID) else { return nil }
        let bytes = withUnsafeBytes(of: uuid.uuid) { Array($0) }
        var characters: [Character] = []
        characters.reserveCapacity(26)
        // Most significant character first; the top character holds 3 bits.
        for index in stride(from: 25, through: 0, by: -1) {
            var value = 0
            for bit in 0..<5 {
                let position = index * 5 + bit
                guard position < 128 else { break }
                let byte = bytes[15 - position / 8]
                if (byte >> UInt8(position % 8)) & 1 == 1 { value |= 1 << bit }
            }
            characters.append(ULID.alphabet[value])
        }
        self.init(rawValue: "\(Kind.prefix)_\(String(characters))")
    }
}
