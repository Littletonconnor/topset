import Contracts
import Testing
import Training

@testable import Settings

@MainActor
@Suite("Which way weight should go")
struct WeightPickScreenTests {
    @Test("opens on what fits the lifter, and on holding after losing")
    func first() {
        #expect(WeightPickScreen.first(after: nil, now: nil, goal: .muscle) == .gain)
        #expect(WeightPickScreen.first(after: nil, now: nil, goal: .strength) == .hold)
        #expect(WeightPickScreen.first(after: nil, now: .lose, goal: .muscle) == .lose)
        #expect(WeightPickScreen.first(after: .lose, now: .lose, goal: .muscle) == .hold)
        #expect(WeightPickScreen.first(after: .gain, now: .gain, goal: .muscle) == .gain)
    }
}
