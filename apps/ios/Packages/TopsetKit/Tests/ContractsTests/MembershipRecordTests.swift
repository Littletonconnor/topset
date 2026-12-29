import Foundation
import Testing

@testable import Contracts

@Suite("Membership on the wire")
struct MembershipRecordTests {
    @Test("reads what the server answers")
    func reads() throws {
        let json = #"{"state":"payment_failed","plan":"monthly","until":"2027-01-20T00:00:00.000Z","renews":true}"#
        let record = try WireFormat.decoder().decode(MembershipRecord.self, from: Data(json.utf8))
        #expect(record.state == .paymentFailed)
        #expect(record.plan == .monthly)
        #expect(record.renews)
        let never = #"{"state":"none","plan":null,"until":null,"renews":false}"#
        #expect(
            try WireFormat.decoder().decode(MembershipRecord.self, from: Data(never.utf8)) == .init(state: .none))
    }

    @Test("a subscription with no renewal facts still sends the key")
    func keepsNull() throws {
        let data = try WireFormat.encoder().encode(MembershipProofRecord(transaction: "a.b.c", renewal: nil))
        #expect(String(bytes: data, encoding: .utf8)?.contains(#""renewal":null"#) == true)
    }

    @Test("free with no end is always open; free that ran out is not")
    func open() {
        let now = Date.now
        #expect(MembershipRecord(state: .free).isOpen(at: now))
        #expect(!MembershipRecord(state: .free, until: now.addingTimeInterval(-1)).isOpen(at: now))
        #expect(!MembershipRecord(state: .ended, until: now.addingTimeInterval(60)).isOpen(at: now))
    }
}
