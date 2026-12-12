import Contracts
import Testing

@testable import Settings

@MainActor
@Suite("Apple Health screen")
struct HealthScreenTests {
    @Test("readings show in their own units")
    func readingText() {
        #expect(HealthScreen.text(.bodyweightLb, value: 182.4) == "182.4 lb")
        #expect(HealthScreen.text(.restingHrBpm, value: 53.6) == "54 bpm")
        #expect(HealthScreen.text(.hrvMs, value: 61) == "61 ms")
        #expect(HealthScreen.text(.sleepMin, value: 440) == "7 h 20 m")
    }
}
