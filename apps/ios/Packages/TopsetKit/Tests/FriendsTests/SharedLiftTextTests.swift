import Testing

@testable import Contracts
@testable import Friends

@Suite("A lift two friends share")
struct SharedLiftTextTests {
    @Test("both gains when both have 12 weeks, else the two levels, never a weight")
    func lines() {
        var lift = SharedLiftRecord(exerciseID: "back-squat", mine: "intermediate", theirs: "advanced")
        #expect(SharedLiftText.line(lift, friend: "Riley") == "You: Intermediate · Riley: Advanced")
        lift.myGainPct = 4.1
        #expect(SharedLiftText.line(lift, friend: "Riley") == "You: Intermediate · Riley: Advanced")
        lift.theirGainPct = 2.6
        #expect(SharedLiftText.line(lift, friend: "Riley") == "You +4.1%, Riley +2.6% in 12 weeks")
        lift = SharedLiftRecord(exerciseID: "plank", mine: nil, theirs: nil)
        #expect(SharedLiftText.line(lift, friend: "Riley") == "You both train it")
    }
}
