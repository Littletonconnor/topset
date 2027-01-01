import Testing

@testable import Store

@Suite("Person check page")
struct PersonCheckPageTests {
    @Test("only the page's own messages are understood")
    func messages() {
        #expect(PersonCheckReport(["state": "asking"]) == .asking)
        #expect(PersonCheckReport(["state": "passed", "token": "abc"]) == .passed("abc"))
        #expect(PersonCheckReport(["state": "failed"]) == .failed(.needsCheck))
        #expect(PersonCheckReport(["state": "passed"]) == nil)
        #expect(PersonCheckReport([:]) == nil)
    }
}
