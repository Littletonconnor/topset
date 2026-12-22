import Contracts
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

    @Test("heavy compound sets (6 reps or fewer) rest at least 3 minutes; lighter ones by the setting")
    func heavySets() throws {
        let athlete = Athlete(
            displayName: "", email: nil, appleUserID: nil, signIn: .email, goal: .strength, experience: .new)
        athlete.preferences = Preferences()
        let heavy = try firstSet(of: "back-squat")
        heavy.exercise?.repsMin = 3
        heavy.exercise?.repsMax = 5
        #expect(RestPolicy.seconds(after: heavy, athlete: athlete) == 180)
        let light = try firstSet(of: "barbell-bench-press")
        light.exercise?.repsMin = 8
        light.exercise?.repsMax = 10
        #expect(RestPolicy.seconds(after: light, athlete: athlete) == 150)
        #expect(Catalog.defaultRest("back-squat", reps: 5) == 180)
        #expect(Catalog.defaultRest("back-squat", reps: 10) == 150)
        #expect(Catalog.defaultRest("dumbbell-lateral-raise", reps: 5) == 90)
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

    @Test("only the last warm-up before the working sets rests, a minute")
    func lastWarmUpRests() throws {
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
        for set in entry.orderedSets { log.update(set, loadLb: 135, reps: 10) }
        log.setWarmUps(entry, on: true)
        let warmups = entry.orderedSets.filter { $0.type == .warmup }
        #expect(warmups.count == 2)
        #expect(RestPolicy.seconds(after: warmups[0], athlete: nil) == 0)
        log.log(warmups[0], via: .row, restSeconds: 0)
        #expect(RestPolicy.seconds(after: warmups[1], athlete: nil) == RestPolicy.warmupSeconds)
    }

    @Test("a lone warm-up rests a minute and never asks for RPE")
    func warmups() throws {
        let set = try firstSet(of: "barbell-bench-press")
        log.setType(set, .warmup)
        #expect(RestPolicy.seconds(after: set, athlete: nil) == RestPolicy.warmupSeconds)
        #expect(!RestPolicy.asksForRPE(after: set, athlete: nil))
    }

    @Test("no warm-up asks for RPE, the last one included, even when asked every set")
    func noWarmUpRPE() throws {
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
        for set in entry.orderedSets { log.update(set, loadLb: 135, reps: 10) }
        log.setWarmUps(entry, on: true)
        let warmups = entry.orderedSets.filter { $0.type == .warmup }
        #expect(warmups.count == 2)
        let athlete = Athlete(
            displayName: "", email: nil, appleUserID: nil, signIn: .email, goal: .strength, experience: .new)
        let preferences = Preferences()
        preferences.rpePrompt = .every
        athlete.preferences = preferences
        for set in warmups {
            #expect(!RestPolicy.asksForRPE(after: set, athlete: nil))
            #expect(!RestPolicy.asksForRPE(after: set, athlete: athlete))
        }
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

    @Test("a lift's last set starts no rest: the next exercise follows")
    func noRestBetweenLifts() throws {
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
        let sets = bench.orderedSets
        #expect(RestPolicy.seconds(after: sets[1], athlete: nil) > 0)
        for set in sets.dropLast() { log.log(set, via: .row, restSeconds: 0) }
        let last = try #require(sets.last)
        #expect(RestPolicy.endsLift(last))
        #expect(RestPolicy.seconds(after: last, athlete: nil) == 0)
    }

    @Test("a superset's last round starts no rest; the rounds before it do")
    func noRestAfterLastRound() throws {
        let workout = log.start()
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        let curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: workout, for: nil)
        log.arrangeSuperset([press, curl], restSeconds: 75)
        let rounds = Array(zip(press.orderedSets, curl.orderedSets))
        for (pressSet, curlSet) in rounds.dropLast() {
            log.log(pressSet, via: .row, restSeconds: 0)
            #expect(RestPolicy.seconds(after: curlSet, athlete: nil) == 75)
            log.log(curlSet, via: .row, restSeconds: 0)
        }
        let (pressSet, curlSet) = try #require(rounds.last)
        log.log(pressSet, via: .row, restSeconds: 0)
        #expect(RestPolicy.seconds(after: curlSet, athlete: nil) == 0)
    }

    @Test("the countdown taps only at marks still ahead")
    func countdownMarks() {
        #expect(RestPolicy.countdownMarks(remaining: 150) == [3, 2, 1, 0])
        #expect(RestPolicy.countdownMarks(remaining: 2.5) == [2, 1, 0])
        #expect(RestPolicy.countdownMarks(remaining: 0.5) == [0])
    }

    @Test("the screen taps and chimes for a rest end only when open and on time")
    func cuesInApp() {
        let end = Date(timeIntervalSince1970: 1_796_000_000)
        #expect(RestPolicy.cuesInApp(endedAt: end, active: true, now: end.addingTimeInterval(0.3)))
        #expect(!RestPolicy.cuesInApp(endedAt: end, active: true, now: end.addingTimeInterval(40)))
        #expect(!RestPolicy.cuesInApp(endedAt: end, active: false, now: end))
    }
}

extension RestPolicyTests {
    @Test("a short pause runs before a mini set, none before a drop, and the usual rest after the last part")
    func parts() throws {
        let entry = log.add(try #require(Catalog.exercise("leg-extension")), to: log.start(), for: nil)
        log.setScheme(SchemeSettings(.restPause, miniSets: 1, pauseSeconds: 20), on: entry)
        let first = try #require(entry.orderedSets.first { $0.type == .working })
        log.planPart(after: first)
        #expect(RestPolicy.seconds(after: first, athlete: nil) == 20)
        log.log(first, via: .row, restSeconds: 20)
        let mini = try #require(entry.orderedSets.first { $0.type == .mini })
        log.planPart(after: mini)
        #expect(RestPolicy.partPause(after: mini) == nil)
        #expect(RestPolicy.seconds(after: mini, athlete: nil) > 20)
        log.setScheme(SchemeSettings(.drop, miniSets: 1), on: entry)
        let second = try #require(entry.orderedSets.first { $0.type == .working && !$0.isLogged })
        log.planPart(after: second)
        #expect(RestPolicy.partPause(after: second) == 0)
    }
}

extension RestPolicyTests {
    @Test("the program's rest wins over the setting, and a skipped warm-up never keeps a finished lift resting")
    func programRest() throws {
        let entry = log.add(try #require(Catalog.exercise("back-squat")), to: log.start(), for: nil)
        log.addSet(to: entry, warmup: true)
        entry.restSeconds = 240
        let working = entry.orderedSets.filter { $0.type != .warmup }
        #expect(RestPolicy.seconds(after: working[0], athlete: nil) == 240)
        for set in working.dropLast() { log.log(set, via: .row, restSeconds: 0) }
        let last = try #require(working.last)
        #expect(RestPolicy.endsLift(last))
        #expect(RestPolicy.seconds(after: last, athlete: nil) == 0)
    }
}
