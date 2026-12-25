import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Settings

@MainActor
@Suite("Workout reminders")
struct WorkoutRemindersTests {
    @Test("a reminder names the program's day, or just the workout with no program")
    func title() {
        #expect(WorkoutReminders.title(.init(at: .now, day: "Push A")) == "Push A today")
        #expect(WorkoutReminders.title(.init(at: .now, day: nil)) == "Workout today")
    }

    @Test("after two weeks away it offers the easier workout, and says how short it is")
    func easier() {
        let push = WorkoutReminderPlan.Reminder(at: .now, day: "Push A", easyMinutes: 35)
        #expect(WorkoutReminders.title(push) == "An easier Push A")
        #expect(WorkoutReminders.body(push) == "Two sets a lift, about 35 min")
        #expect(WorkoutReminders.title(.init(at: .now, day: nil, easyMinutes: 35)) == "An easier workout")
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
        #expect(WorkoutReminders.due(in: context, now: .now).count > 10)
        let clock = ContinuousClock()
        // The fastest: other tests running beside it only add to a run.
        let fastest = try #require(
            (0..<5).map { _ in clock.measure { _ = WorkoutReminders.due(in: context, now: .now) } }.min())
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
