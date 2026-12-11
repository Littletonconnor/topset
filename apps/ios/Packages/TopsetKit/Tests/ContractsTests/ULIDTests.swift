import Foundation
import Testing

@testable import Contracts

@Suite("ULID")
struct ULIDTests {
    @Test("26 characters of Crockford base32")
    func shape() {
        let ulid = ULID.make()
        #expect(ulid.count == 26)
        #expect(ULID.isValid(ulid))
        #expect(!ULID.isValid("01JEB2W9K1C4F8T0V3M6Q7Z2HI"))
    }

    @Test("later ids sort after earlier ones")
    func sortsByTime() {
        let earlier = ULID.make(at: Date(timeIntervalSince1970: 1_700_000_000))
        let later = ULID.make(at: Date(timeIntervalSince1970: 1_700_000_001))
        #expect(earlier < later)
    }

    @Test("the time part encodes milliseconds since 1970")
    func timePart() {
        let ulid = ULID.make(at: Date(timeIntervalSince1970: 0))
        #expect(ulid.hasPrefix("0000000000"))
    }
}
