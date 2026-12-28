import Testing

@testable import DesignSystem

@MainActor
@Suite("A number in a box")
struct NumberBoxTests {
    @Test("typing starts from the number, or an empty box for a range")
    func digits() {
        #expect(NumberBox.digits(of: "5+") == "5")
        #expect(NumberBox.digits(of: "72.5") == "72.5")
        #expect(NumberBox.digits(of: "8–10").isEmpty)
    }

    @Test("either decimal mark is a number, and words aren't")
    func number() {
        #expect(NumberBox.number("72,5") == 72.5)
        #expect(NumberBox.number("") == nil)
    }
}
