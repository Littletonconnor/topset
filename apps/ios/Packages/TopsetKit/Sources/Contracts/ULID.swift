import Foundation

/// A ULID: 48 bits of milliseconds then 80 random bits, in Crockford base32.
/// Ids made on the phone sort by creation time and never need renaming when
/// they reach the server (RFC 0008, part 1).
public enum ULID {
    static let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")

    /// A new ULID, such as "01JEB2W9K1C4F8T0V3M6Q7Z2HD".
    public static func make(at date: Date = .now) -> String {
        var generator = SystemRandomNumberGenerator()
        return make(at: date, using: &generator)
    }

    static func make(at date: Date, using generator: inout some RandomNumberGenerator) -> String {
        let milliseconds = UInt64(max(0, date.timeIntervalSince1970 * 1000))
        var characters: [Character] = []
        characters.reserveCapacity(26)
        // 10 characters of time, most significant first: 50 bits, the top 2 always 0.
        for index in stride(from: 9, through: 0, by: -1) {
            characters.append(alphabet[Int((milliseconds >> UInt64(index * 5)) & 0x1F)])
        }
        // 16 characters of randomness: 80 bits.
        for _ in 0..<16 {
            characters.append(alphabet[Int(generator.next(upperBound: UInt8(32)))])
        }
        return String(characters)
    }

    /// A link's code, such as "7K3M9Q2X5V": as many random characters as a friend link has, so nobody guesses one.
    public static func linkCode() -> String {
        var generator = SystemRandomNumberGenerator()
        return String((0..<10).map { _ in alphabet[Int(generator.next(upperBound: UInt8(32)))] })
    }

    /// True when `text` is 26 characters of Crockford base32.
    public static func isValid(_ text: some StringProtocol) -> Bool {
        text.count == 26 && text.allSatisfy { alphabet.contains($0) }
    }
}
