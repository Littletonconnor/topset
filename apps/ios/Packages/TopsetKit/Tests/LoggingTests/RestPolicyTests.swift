import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Logging

@MainActor
@Suite("Rest policy")
struct RestPolicyTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func firstSet(of exerciseID: String) throws -> WorkoutSet {
        let exercise = try #require(Catalog.exercise(exerciseID))
        return try #require(log.add(exercise, to: log.start(), for: nil).orderedSets.first)
    }

    @Test("compound and isolation sets rest by the lifter's settings")
    func bySetting() throws {
        let athlete = Athlete(
            displayName: "",
            email: nil,
            appleUserID: nil,
            signIn: .email,
            goal: .strength,
            experience: .intermediate
        )
        let preferences = Preferences()
        preferences.restCompoundSeconds = 180
        preferences.restAccessorySeconds = 60
        athlete.preferences = preferences
        #expect(RestPolicy.seconds(after: try firstSet(of: "barbell-bench-press"), athlete: athlete) == 180)
        #expect(RestPolicy.seconds(after: try firstSet(of: "dumbbell-lateral-raise"), athlete: athlete) == 60)
        preferences.restAutostart = false
        #expect(RestPolicy.seconds(after: try firstSet(of: "barbell-bench-press"), athlete: athlete) == 0)
    }

    @Test("RPE is asked on working sets, on drop sets only when asked every set, and never when off")
    func rpePrompt() throws {
        let athlete = Athlete(
            displayName: "", email: nil, appleUserID: nil, signIn: .email, goal: .strength, experience: .new)
        let preferences = Preferences()
        athlete.preferences = preferences
        let set = try firstSet(of: "barbell-bench-press")
        #expect(RestPolicy.asksForRPE(after: set, athlete: athlete))
        log.setType(set, .drop)
        #expect(!RestPolicy.asksForRPE(after: set, athlete: athlete))
        preferences.rpePrompt = .every
        #expect(RestPolicy.asksForRPE(after: set, athlete: athlete))
        preferences.rpePrompt = .never
        log.setType(set, .working)
        #expect(!RestPolicy.asksForRPE(after: set, athlete: athlete))
    }

    @Test("warm-ups rest a minute and never ask for RPE")
    func warmups() throws {
        let set = try firstSet(of: "barbell-bench-press")
        log.setType(set, .warmup)
        #expect(RestPolicy.seconds(after: set, athlete: nil) == RestPolicy.warmupSeconds)
        #expect(!RestPolicy.asksForRPE(after: set, athlete: nil))
    }

    @Test("a superset rests only after the round, for the superset's rest")
    func superset() throws {
        let workout = log.start()
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        let curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: workout, for: nil)
        log.arrangeSuperset([press, curl], restSeconds: 75)
        let first = try #require(press.orderedSets.first)
        #expect(RestPolicy.seconds(after: first, athlete: nil) == 0)
        log.log(first, via: .row, restSeconds: 0)
        #expect(RestPolicy.seconds(after: try #require(curl.orderedSets.first), athlete: nil) == 75)
    }

    @Test("the countdown taps only at marks still ahead")
    func countdownMarks() {
        #expect(RestPolicy.countdownMarks(remaining: 150) == [3, 2, 1, 0])
        #expect(RestPolicy.countdownMarks(remaining: 2.5) == [2, 1, 0])
        #expect(RestPolicy.countdownMarks(remaining: 0.5) == [0])
    }
}
