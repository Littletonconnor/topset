import Testing

@testable import Logging
@testable import Training

@Suite("Typing a treadmill's speed")
struct SpeedTypingTests {
    @Test("mph and km/h read back as typed, with a comma or a point")
    func units() throws {
        let miles = try #require(SpeedTyping.speed("3.0", unit: .mi))
        #expect(abs(miles - 1.341_12) < 0.0001 && SpeedTyping.text(miles, unit: .mi) == "3.0")
        let km = try #require(SpeedTyping.speed("5,5", unit: .km))
        #expect(SpeedTyping.text(km, unit: .km) == "5.5")
    }

    @Test("nothing, zero, or faster than anyone runs can't be saved")
    func refused() {
        for text in ["", "0", "-3", "300", "fast"] { #expect(SpeedTyping.speed(text, unit: .mi) == nil) }
    }
}
