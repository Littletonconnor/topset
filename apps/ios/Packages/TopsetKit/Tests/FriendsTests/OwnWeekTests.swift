import Foundation
import HistoryFiles
import SwiftData
import Testing
import Training

@testable import Contracts
@testable import Friends
@testable import Store

@MainActor
@Suite("The lifter's own week")
struct OwnWeekTests {
    private let container: ModelContainer
    private let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Thursday noon, so the days before it are in the same week.
    private var now: Date { WeekDays(containing: .now).interval.start.addingTimeInterval(3.5 * 86_400) }

    private func walk(daysAgo: Double, metres: Double) {
        log.logRun(
            RunEntry(
                exerciseID: RunExercises.walk, startedAt: now.addingTimeInterval(-daysAgo * 86_400),
                metres: metres, seconds: metres))
    }

    /// Brings in lifting days through the importer, as one file would.
    private func lift(daysAgo: [Double], sets: Int = 1) throws {
        let rows = daysAgo.flatMap { ago in
            let day = LocalDate.string(for: now.addingTimeInterval(-ago * 86_400))
            return (0..<sets).map { "\(day) 07:00:00,Upper,Bench Press (Barbell),\(135 + $0),8" }
        }
        let text = (["Date,Workout Name,Exercise Name,Weight (lbs),Reps"] + rows).joined(separator: "\n")
        HistoryImporter(context: container.mainContext).apply(try HistoryFile.read(text), fileName: "history.csv")
    }

    private func lift(daysAgo: Double) throws { try lift(daysAgo: [daysAgo]) }

    @Test("counts lifting days on the bar and walks on the trail, since Monday only")
    func week() throws {
        try lift(daysAgo: 1)
        try lift(daysAgo: 8)
        walk(daysAgo: 2, metres: 3000)
        walk(daysAgo: 9, metres: 5000)
        let week = OwnWeek.read(in: container.mainContext, now: now)
        #expect(week.days == [LocalDate.string(for: now.addingTimeInterval(-86_400))])
        #expect(week.metres == 3000)
        #expect(week.cardioMinutes == 50)
        #expect(week.sets == 1 && week.newestSets == 1)
    }

    @Test("counts the week's working sets, and the newest workout's among them")
    func sets() throws {
        try lift(daysAgo: [2], sets: 5)
        try lift(daysAgo: [1], sets: 3)
        try lift(daysAgo: [8], sets: 4)
        let week = OwnWeek.read(in: container.mainContext, now: now)
        #expect(week.sets == 8 && week.newestSets == 3)
    }

    @Test("reads back to the first day of a challenge that is on, and keeps the week's own count")
    func sinceChallenge() throws {
        try lift(daysAgo: [1], sets: 3)
        try lift(daysAgo: [6], sets: 4)
        walk(daysAgo: 6, metres: 2000)
        let day = { LocalDate.string(for: now.addingTimeInterval($0 * 86_400)) }
        let challenge = ChallengeRecord(
            id: "chl_1", kind: .week, exerciseID: nil, startsOn: day(-6), endsOn: day(0), state: .running,
            invitedBy: "r", canPause: true, members: [])
        let own = OwnWeek.read(
            in: container.mainContext,
            for: ChallengesRecord(invites: [], running: [challenge], past: [], trophies: []), now: now)
        #expect(own.sets == 3 && own.metres == 0)
        #expect(own.total(from: day(-6), to: day(0)) == .init(days: 2, sets: 7, metres: 2000, minutes: 33))
        #expect(own.total(from: day(-7), to: day(0)) == nil)
    }

    @Test("plans the days of the running program as last changed, not of one it replaced")
    func planned() throws {
        func day(_ name: String, _ weekday: Weekday) -> ProgramDay {
            let bench = Prescription(
                slotKey: "", exerciseID: "barbell-bench-press", sets: 3, reps: WireRange(min: 6, max: 8),
                target: .load(lb: 135), rpe: WireRange(min: 8, max: 8), restSeconds: 120)
            return ProgramDay(dayKey: "", name: name, weekday: weekday, prescriptions: [bench])
        }
        let book = ProgramBook(context: container.mainContext)
        let start = now.addingTimeInterval(-10 * 86_400)
        var plan = ProgramSpec(name: "Upper", goal: "muscle", weeks: 8, days: [day("Push", .mon)])
        #expect(OwnWeek.read(in: container.mainContext, now: now).planned == nil)
        book.start(plan, startOn: start, at: start)
        plan.name = "Upper/Lower"
        let running = book.start(plan, startOn: start, at: start.addingTimeInterval(60))
        #expect(OwnWeek.read(in: container.mainContext, now: now).planned == 1)
        plan.days = [day("Push", .mon), day("Pull", .wed), day("Legs", .fri)]
        try #require(book.save(plan, to: running, at: start.addingTimeInterval(120)) != nil)
        #expect(OwnWeek.read(in: container.mainContext, now: now).planned == 3)
    }

    @Test("a full week reads inside its budget with 80 workouts on the phone")
    func budget() throws {
        // One file, not one per day: each import works out the whole history again, so 80 took two minutes.
        try lift(daysAgo: (0..<20).flatMap { week in (0..<4).map { Double(week * 7 + $0) } }, sets: 15)
        let saved = try container.mainContext.fetchCount(FetchDescriptor<Workout>())
        #expect(saved == 80)
        for day in 0..<4 { walk(daysAgo: Double(day), metres: 3000) }
        let limit = try Self.budget("own_week")
        _ = OwnWeek.read(in: container.mainContext, now: now)
        let clock = ContinuousClock()
        let times = (0..<20).map { _ in clock.measure { _ = OwnWeek.read(in: container.mainContext, now: now) } }
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "own_week took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/FriendsTests/OwnWeekTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
