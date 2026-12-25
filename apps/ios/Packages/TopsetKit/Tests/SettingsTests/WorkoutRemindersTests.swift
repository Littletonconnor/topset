import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training
import UserNotifications

@testable import Settings

@MainActor
@Suite("Workout reminders")
struct WorkoutRemindersTests {
    @Test("a day that can move carries where to, and its actions offer tomorrow")
    func move() {
        let move = ReminderNote.Move(dayKey: "a", to: "2026-12-29")
        let content = WorkoutReminders.content(.init(at: .now, title: "Push A today", body: "Bench first", move: move))
        #expect(content.categoryIdentifier == WorkoutReminders.movable)
        #expect(WorkoutReminders.move(from: content) == move)
        let fixed = WorkoutReminders.content(.init(at: .now, title: "Workout today", body: "", move: nil))
        #expect(fixed.categoryIdentifier == WorkoutReminders.fixed)
        #expect(WorkoutReminders.move(from: fixed) == nil)
        let actions = Dictionary(
            uniqueKeysWithValues: WorkoutReminders.categories.map { ($0.identifier, $0.actions.map(\.title)) })
        #expect(actions[WorkoutReminders.movable] == ["Start", "Remind me in an hour", "Move to tomorrow"])
        #expect(actions[WorkoutReminders.fixed] == ["Start", "Remind me in an hour"])
    }

    @Test("a picked time round-trips through minutes after midnight")
    func roundTrip() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let date = WorkoutReminders.date(minutes: 7 * 60 + 15, calendar: calendar)
        #expect(WorkoutReminders.minutes(of: date, calendar: calendar) == 435)
    }

    @Test("four weeks of reminders are worked out within their budget")
    func budget() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let athlete = Profile(context: context).create(
            name: "Sam", account: .init(email: nil, appleUserID: "apple"), goal: .strength, experience: .intermediate)
        athlete.preferences?.notifyReminder = true
        athlete.preferences?.reminderMinutes = 18 * 60
        let lifts = ["back-squat", "barbell-bench-press", "barbell-row", "romanian-deadlift", "lat-pulldown"]
        let days = Weekday.allCases.prefix(6).map { weekday in
            ProgramDay(
                dayKey: weekday.rawValue, name: weekday.rawValue, weekday: weekday,
                prescriptions: lifts.map { id in
                    Prescription(
                        slotKey: "\(weekday.rawValue).\(id)", exerciseID: id, sets: 3, reps: WireRange(min: 6, max: 8),
                        target: .load(lb: 135), restSeconds: 120)
                })
        }
        _ = ProgramBook(context: context).start(
            ProgramSpec(
                name: "Block", goal: "strength", weeks: 12, deload: PlanDeload(weeks: [12]), days: Array(days)),
            startOn: .now.addingTimeInterval(-14 * 86_400))
        let log = WorkoutLog(context: context)
        for (index, day) in days.enumerated() {
            let date = Date.now.addingTimeInterval(-Double(index * 2 + 1) * 86_400)
            let workout = log.start(day, for: nil, at: date)
            for exercise in workout.orderedExercises {
                for set in exercise.orderedSets { log.log(set, via: .row, restSeconds: 0, at: date) }
            }
            _ = log.finish(workout, at: date)
        }
        let limit = try Self.budget("workout_reminders")
        #expect(ReminderNotes.due(in: context, now: .now).count > 10)
        let clock = ContinuousClock()
        // The fastest: other tests running beside it only add to a run.
        let fastest = try #require(
            (0..<5).map { _ in clock.measure { _ = ReminderNotes.due(in: context, now: .now) } }.min())
        #expect(fastest < .milliseconds(limit), "workout_reminders took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/SettingsTests/WorkoutRemindersTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
