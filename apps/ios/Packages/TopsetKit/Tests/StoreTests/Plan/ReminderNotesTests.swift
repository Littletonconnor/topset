import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Reminders to send")
struct ReminderNotesTests {
    let container: ModelContainer
    let defaults: UserDefaults
    /// Monday 7 December 2026, 9 AM.
    let monday: Date
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "reminder-notes-\(UUID().uuidString)"))
        monday = try #require(
            Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 9)))
        _ = Profile(context: container.mainContext).create(
            name: "Sam", account: .init(email: nil, appleUserID: "apple"), goal: .strength, experience: .new)
    }

    private var preferences: Preferences? { Profile(context: context).current()?.preferences }

    /// Finished workouts at 6 PM, this many days before Monday.
    private func train(daysAgo: [Int], hour: Double = 18) throws {
        let log = WorkoutLog(context: context)
        for days in daysAgo {
            let date = monday.addingTimeInterval((hour - 9) * 3_600 - Double(days) * 86_400)
            let workout = log.start(name: "Upper", at: date)
            let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
            for set in entry.orderedSets where set.type != .warmup {
                log.update(set, loadLb: 135, reps: 8)
                log.log(set, via: .row, restSeconds: 0, at: date)
            }
            _ = log.finish(workout, at: date.addingTimeInterval(3_000))
        }
    }

    private func startProgram() {
        let days = [("a", "Full Body A", Weekday.mon), ("b", "Full Body B", .tue)].map { key, name, weekday in
            ProgramDay(
                dayKey: key, name: name, weekday: weekday,
                prescriptions: [
                    Prescription(
                        slotKey: "\(key).1", exerciseID: "leg-press", sets: 3, reps: WireRange(min: 10, max: 10),
                        target: .load(lb: 150), restSeconds: 120)
                ])
        }
        ProgramBook(context: context).start(
            ProgramSpec(name: "First", goal: "general", weeks: 8, days: days), startOn: monday)
    }

    @Test("Today asks after the third workout, for a week, and never again")
    func ask() async throws {
        try train(daysAgo: [5, 3])
        #expect(await ReminderNotes.ask(in: context, now: monday, defaults: defaults) == nil)
        try train(daysAgo: [2])
        #expect(await ReminderNotes.ask(in: context, now: monday, defaults: defaults)?.weekday == 18 * 60)
        let later = monday.addingTimeInterval(6 * 86_400)
        #expect(await ReminderNotes.ask(in: context, now: later, defaults: defaults) != nil)
        let muchLater = monday.addingTimeInterval(8 * 86_400)
        #expect(await ReminderNotes.ask(in: context, now: muchLater, defaults: defaults) == nil)
    }

    @Test("it doesn't ask once reminders are on, or of someone who picked a time before")
    func answered() async throws {
        try train(daysAgo: [5, 3, 2])
        preferences?.reminderMinutes = 7 * 60
        #expect(await ReminderNotes.ask(in: context, now: monday, defaults: defaults) == nil)
        preferences?.reminderMinutes = nil
        preferences?.notifyReminder = true
        #expect(await ReminderNotes.ask(in: context, now: monday, defaults: defaults) == nil)
    }

    @Test("it comes half an hour before the usual start, or at the time the lifter picked")
    func when() throws {
        try train(daysAgo: [5, 4, 3])
        startProgram()
        preferences?.notifyReminder = true
        let learned = try #require(ReminderNotes.due(in: context, now: monday, defaults: defaults).first)
        #expect(learned.at == monday.addingTimeInterval(8.5 * 3_600))
        #expect(learned.title == "Full Body A today")
        #expect(learned.body.hasPrefix("Leg Press first"))
        preferences?.reminderMinutes = 12 * 60
        let picked = ReminderNotes.due(in: context, now: monday, defaults: defaults).first
        #expect(picked?.at == monday.addingTimeInterval(3 * 3_600))
    }

    @Test("a morning run leaves tonight's reminder; a workout takes it back")
    func afterARun() throws {
        startProgram()
        preferences?.notifyReminder = true
        let run = RunEntry(
            exerciseID: RunExercises.treadmillWalk, startedAt: monday.addingTimeInterval(-7_200), metres: 5_000,
            seconds: 1_800, detail: nil)
        #expect(WorkoutLog(context: context).logRun(run) != nil)
        #expect(!ReminderNotes.hasLifted(on: monday, in: context))
        let due = ReminderNotes.due(in: context, now: monday, defaults: defaults).first
        #expect(due?.title == "Full Body A today")
        try train(daysAgo: [0], hour: 7)
        #expect(ReminderNotes.hasLifted(on: monday, in: context))
    }

    @Test("a day moves to tomorrow only when tomorrow is free")
    func move() throws {
        startProgram()
        preferences?.notifyReminder = true
        let notes = ReminderNotes.due(in: context, now: monday, defaults: defaults)
        #expect(notes.first?.move == nil)
        let tuesday = try #require(notes.dropFirst().first?.move)
        #expect(tuesday == .init(dayKey: "b", to: "2026-12-09"))
        ProgramBook(context: context).move(tuesday, at: monday.addingTimeInterval(86_400))
        let after = ReminderNotes.due(in: context, now: monday, defaults: defaults)
        #expect(LocalDate.string(for: try #require(after.dropFirst().first).at) == "2026-12-09")
    }

    @Test("with no program it names the workout done longest ago")
    func noProgram() throws {
        try train(daysAgo: [5, 4, 3])
        Profile(context: context).current()?.trainingDays = [.mon, .wed]
        preferences?.notifyReminder = true
        let notes = ReminderNotes.due(in: context, now: monday, defaults: defaults)
        #expect(notes.first?.title == "Workout today")
        #expect(notes.first?.body == "Upper is next")
        #expect(notes.first?.move == nil)
    }

    @Test("none while the setting is off")
    func off() {
        startProgram()
        #expect(ReminderNotes.due(in: context, now: monday, defaults: defaults).isEmpty)
    }
}

extension ReminderNotesTests {
    @Test("the usual start is worked out for Today within its budget")
    func budget() async throws {
        try train(daysAgo: Array(2...31))
        let limit = try Self.budget("usual_start")
        _ = await UsualStart.load(from: container, defaults: defaults)
        let clock = ContinuousClock()
        var fastest = Duration.seconds(60)
        for _ in 0..<5 {
            let time = await clock.measure { _ = await UsualStart.load(from: container, defaults: defaults) }
            fastest = min(fastest, time)
        }
        #expect(fastest < .milliseconds(limit), "usual_start took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/Plan/ReminderNotesTests.swift is eight levels below the root.
        for _ in 0..<8 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        return try #require(budgets.first { $0["id"] as? String == id }?["limit"] as? Int)
    }
}
