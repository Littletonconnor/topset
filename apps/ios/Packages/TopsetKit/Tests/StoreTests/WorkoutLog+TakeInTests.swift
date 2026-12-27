import APIClient
import Contracts
import Foundation
import SwiftData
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
        var story = try await Story(seed: seed)
        // Reps name a set, so each number is used once.
        for reps in 2...30 { try await story.act(reps: reps) }
        try await story.finish()
        let sets = story.expected.sorted()
        let trail = Testing.Comment(rawValue: story.trail.joined(separator: ", "))
        for phone in story.phones {
            #expect(phone.reps.flatMap(\.self).sorted() == sets, trail)
            #expect(phone.queued == 0, trail)
            #expect(phone.workout?.status == .completed, trail)
        }
        let id = try #require(story.phones[0].workout?.id)
        let stored = try #require(story.account.session(id))
        #expect(stored.exercises.flatMap(\.sets).compactMap(\.reps).sorted() == sets, trail)
    }
}

/// Two phones holding one running workout, and what each has done to it.
@MainActor
private struct Story {
    let account = Account()
    var phones: [Phone]
    /// The reps of every set that should be there in the end.
    private(set) var expected: Set<Int> = [1]
    private(set) var trail: [String] = []

    private let athlete = AthleteID()
    private let start = Date(timeIntervalSince1970: Date.now.timeIntervalSince1970.rounded(.down) - 3600)
    private var dice: Dice
    private var now = Date.now
    /// A phone corrects and takes back only its own sets: which phone wins a set both changed is for the
    /// planned tests to say.
    private var mine: [[Int]] = [[], []]

    init(seed: UInt64) async throws {
        dice = Dice(seed)
        phones = [try Phone(), try Phone()]
        let workout = phones[0].log.start(at: start)
        phones[0].log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        try phones[0].logSet(reps: 1, at: start.addingTimeInterval(60))
        await sync(phones[0])
        let through = LocalDate.adding(days: 1, to: LocalDate.string(for: .now))
        _ = try await phones[1].engine.restorePage(through: through, using: api)
        try #require(phones[1].reps == [[1]])
        let network = Mutex(Dice(seed &+ 1_000))
        account.fail {
            switch network.withLock({ $0.roll(5) }) {
            case 0: .offline
            case 1: .answerLost
            default: nil
            }
        }
    }

    private var api: TopsetAPI { TopsetAPI(baseURL: URL(filePath: "/"), token: "dev", transport: account) }

    private func sync(_ phone: Phone) async {
        _ = await phone.engine.drain(using: api, athleteID: athlete, now: now)
    }

    /// One phone does one thing.
    mutating func act(reps: Int) async throws {
        let who = dice.roll(2)
        let phone = phones[who]
        now += 60
        switch dice.roll(8) {
        case 0, 1, 2:
            try phone.logSet(reps: reps, at: start.addingTimeInterval(Double(reps) * 60))
            mine[who].append(reps)
            expected.insert(reps)
            trail.append("phone \(who) logs \(reps)")
        case 3:
            guard let old = mine[who].popLast(), let set = phone.set(reps: old) else { return }
            phone.log.update(set, loadLb: 185, reps: reps)
            mine[who].append(reps)
            expected.remove(old)
            expected.insert(reps)
            trail.append("phone \(who) corrects \(old) to \(reps)")
        case 4:
            guard let old = mine[who].popLast(), let set = phone.set(reps: old) else { return }
            if dice.roll(2) == 0 { phone.log.unlog(set) } else { _ = phone.log.delete(set) }
            expected.remove(old)
            trail.append("phone \(who) takes back \(old)")
        case 5:
            phones[who].relaunch()
            trail.append("phone \(who) closes and opens the app")
        default:
            await sync(phone)
            trail.append("phone \(who) syncs")
        }
    }

    /// Finishes on either phone, then lets both catch up on a network that works.
    mutating func finish() async throws {
        let phone = phones[dice.roll(2)]
        let workout = try #require(phone.workout)
        _ = phone.log.finish(workout, at: start.addingTimeInterval(3000))
        account.fail { nil }
        for _ in 0..<4 {
            // Past every wait after a failed try, and past the time between two reads of recent workouts.
            now += 3 * 3600
            for phone in phones { await sync(phone) }
        }
    }
}

/// One phone of the account, with its own database.
@MainActor
struct Phone {
    let container: ModelContainer
    private(set) var engine: SyncEngine
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        engine = SyncEngine(modelContainer: container)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Closes the app and opens it again: only what the database holds is left.
    mutating func relaunch() { engine = SyncEngine(modelContainer: container) }

    var unanswered: Int {
        (try? container.mainContext.fetchCount(FetchDescriptor<UnansweredSave>())) ?? -1
    }

    var workout: Workout? {
        (try? container.mainContext.fetch(FetchDescriptor<Workout>()))?.first
    }

    var queued: Int {
        (try? container.mainContext.fetchCount(FetchDescriptor<OutboxEntry>())) ?? -1
    }

    /// The reps of each logged set, lift by lift.
    var reps: [[Int]] {
        workout?.orderedExercises.map { $0.orderedSets.filter(\.isLogged).compactMap(\.reps) }
            .filter { !$0.isEmpty } ?? []
    }

    /// Logs the lift's next planned set, or one more when none is left.
    @discardableResult func logSet(reps: Int, lift: Int = 0, at date: Date) throws -> WorkoutSet {
        let exercise = try #require(workout?.orderedExercises[lift])
        if !exercise.orderedSets.contains(where: { !$0.isLogged }) { log.addSet(to: exercise) }
        let set = try #require(exercise.orderedSets.first { !$0.isLogged })
        log.update(set, loadLb: 185, reps: reps)
        log.log(set, via: .row, restSeconds: 0, at: date)
        return set
    }

    /// The logged set with this many reps.
    func set(reps: Int) -> WorkoutSet? {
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
