import Testing

@testable import Contracts

@Suite("Typed ids")
struct TypedIDTests {
    @Test("a new id is its prefix and a ULID")
    func newID() {
        let id = SessionID()
        #expect(id.rawValue.hasPrefix("ses_"))
        #expect(SessionID(rawValue: id.rawValue) == id)
    }

    @Test("an id of another kind is refused")
    func wrongKind() {
        #expect(SetID(rawValue: SessionID().rawValue) == nil)
        #expect(SessionID(rawValue: "ses_not-a-ulid") == nil)
    }
}
