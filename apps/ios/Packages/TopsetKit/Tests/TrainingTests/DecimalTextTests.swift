import Testing

@testable import Training

@Suite("Decimal text")
struct DecimalTextTests {
    @Test("whole numbers have no decimals; fractions keep up to two places")
    func text() {
        #expect(decimalText(185) == "185")
        #expect(decimalText(187.5) == "187.5")
        #expect(decimalText(2.25) == "2.25")
        #expect(decimalText(8.5) == "8.5")
    }
}
