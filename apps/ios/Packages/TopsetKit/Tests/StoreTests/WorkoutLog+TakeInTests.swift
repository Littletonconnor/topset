import APIClient
import Contracts
import Foundation
import Synchronization
import Testing
import Training

@testable import Store

/// The same promise as the planned sync tests, held to orders nobody planned: two phones log, correct and
/// take back sets in one workout while the network comes and goes. Whatever the order, once both phones
/// have been online for a while they and the server hold the same sets: every one logged, none twice.
@MainActor
@Suite("Sync engine: any order, any network")
struct WorkoutLogTakeInTests {
    @Test("no set is lost, doubled or brought back", arguments: 1...100)
    func anyOrder(_ seed: UInt64) async throws {
        var dice = Dice(seed)
        let network = Mutex(Dice(seed &+ 1_000))
        let account = Account()
        let api = TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: account)
        let athlete = AthleteID()
        let start = Date(timeIntervalSince1970: Date.now.timeIntervalSince1970.rounded(.down) - 3600)
        let phones = [try Phone(), try Phone()]
        var trail: [String] = []

        let workout = phones[0].log.start(at: start)
        phones[0].log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        try phones[0].logSet(reps: 1, at: start.addingTimeInterval(60))
        _ = await phones[0].engine.drain(using: api, athleteID: athlete)
        _ = try await phones[1].engine.restorePage(
            through: LocalDate.adding(days: 1, to: LocalDate.string(for: .now)), using: api)
        try #require(phones[1].reps == [[1]])

        account.fail {
            switch network.withLock({ $0.roll(5) }) {
            case 0: .offline
            case 1: .answerLost
            default: nil
            }
        }
        // Reps name a set, so each number is used once. A phone corrects and takes back only its own sets:
        // which phone wins a set both changed is for the planned tests to say.
        var expected: Set<Int> = [1]
        var mine: [[Int]] = [[], []]
        var now = Date.now
        for reps in 2...30 {
            let who = dice.roll(2)
            let phone = phones[who]
            now += 60
            switch dice.roll(7) {
            case 0, 1, 2:
                try phone.logSet(reps: reps, at: start.addingTimeInterval(Double(reps) * 60))
                mine[who].append(reps)
                expected.insert(reps)
                trail.append("phone \(who) logs \(reps)")
            case 3:
                guard let old = mine[who].popLast(), let set = phone.set(reps: old) else { continue }
                phone.log.update(set, loadLb: 185, reps: reps)
                mine[who].append(reps)
                expected.remove(old)
                expected.insert(reps)
                trail.append("phone \(who) corrects \(old) to \(reps)")
            case 4:
                guard let old = mine[who].popLast(), let set = phone.set(reps: old) else { continue }
                if dice.roll(2) == 0 { phone.log.unlog(set) } else { _ = phone.log.delete(set) }
                expected.remove(old)
                trail.append("phone \(who) takes back \(old)")
            default:
                _ = await phone.engine.drain(using: api, athleteID: athlete, now: now)
                trail.append("phone \(who) syncs")
            }
        }
        let finisher = phones[dice.roll(2)]
        let running = try #require(finisher.workout)
        _ = finisher.log.finish(running, at: start.addingTimeInterval(3000))

        account.fail { nil }
        for _ in 0..<4 {
            // Past every wait after a failed try, and past the time between two reads of recent workouts.
            now += 3 * 3600
            for phone in phones { _ = await phone.engine.drain(using: api, athleteID: athlete, now: now) }
        }
        let story = Testing.Comment(rawValue: trail.joined(separator: ", "))
        for phone in phones {
            #expect(phone.reps.flatMap(\.self).sorted() == expected.sorted(), story)
            #expect(phone.queued == 0, story)
            #expect(phone.workout?.status == .completed, story)
        }
        let stored = try #require(account.session(workout.id))
        #expect(stored.exercises.flatMap(\.sets).compactMap(\.reps).sorted() == expected.sorted(), story)
    }
}

extension Phone {
    /// The logged set with this many reps.
    fileprivate func set(reps: Int) -> WorkoutSet? {
        workout?.exercises.flatMap(\.sets).first { $0.isLogged && $0.reps == reps }
    }
}

/// Numbers that look random and are the same every run, so a failure's seed replays it.
private struct Dice {
    private var state: UInt64
    init(_ seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 }
    mutating func roll(_ count: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(count))
    }
}
