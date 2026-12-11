import Testing

@testable import Training

@Suite("Pounds")
struct PoundsTests {
    @Test("whole pounds have no decimals; halves keep one")
    func text() {
        #expect(poundsText(185) == "185")
        #expect(poundsText(187.5) == "187.5")
        #expect(poundsText(2.25) == "2.25")
        #expect(decimalText(8.5) == "8.5")
    }
}
