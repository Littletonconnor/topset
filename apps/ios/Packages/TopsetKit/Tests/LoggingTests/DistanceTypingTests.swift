import Testing
import Training

@testable import Logging

@Suite("Typing a distance")
struct DistanceTypingTests {
    @Test("a rower's meters are whole, and nothing or zero is no distance")
    func metres() {
        #expect(DistanceTyping.text(4180.4, scale: .metres) == "4180")
        #expect(DistanceTyping.metres("4180", scale: .metres) == 4180)
        #expect(DistanceTyping.metres("", scale: .metres) == nil)
        #expect(DistanceTyping.metres("0", scale: .long) == nil)
    }

    @Test("a comma is a decimal point")
    func comma() throws {
        let typed = try #require(DistanceTyping.metres("2,5", scale: .long))
        #expect(DistanceTyping.text(typed, scale: .long) == "2.50")
    }
}
