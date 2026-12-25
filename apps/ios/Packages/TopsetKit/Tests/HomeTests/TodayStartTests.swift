import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Home

@MainActor
@Suite("Start workout from outside the app")
struct TodayStartTests {
    let container: ModelContainer
    /// Wednesday 9 December 2026, midday.
    let now: Date

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        now = try #require(
            Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 12)))
    }

    private var context: ModelContext { container.mainContext }

    private func program(_ weekdays: [Weekday?], startOn: Date) {
        let days = weekdays.enumerated().map { index, weekday in
            ProgramDay(
                dayKey: "d\(index)", name: "Day \(index + 1)", weekday: weekday,
                prescriptions: [
                    Prescription(
                        slotKey: "d\(index).1", exerciseID: "back-squat", sets: 3, reps: WireRange(min: 4, max: 6),
                        target: .load(lb: 200), rpe: WireRange(min: 8, max: 8), restSeconds: 120)
                ])
        }
        ProgramBook(context: context).start(
            ProgramSpec(name: "Block", goal: "strength", weeks: 8, deload: PlanDeload(weeks: [6]), days: days),
            startOn: startOn)
    }

    private func startedDay() -> String? {
        guard case .day(let day) = TodayStart.resolve(in: context, now: now) else { return nil }
        return day.name
    }

    @Test("starts today's planned day, and offers a choice once it's done")
    func today() throws {
        program([.mon, .wed], startOn: now.addingTimeInterval(-2 * 86_400))
        #expect(startedDay() == "Day 2")
        guard case .day(let day) = TodayStart.resolve(in: context, now: now) else { return }
        let log = WorkoutLog(context: context)
        let workout = log.start(day, for: nil, at: now)
        let set = try #require(workout.orderedExercises.first?.orderedSets.first)
        log.log(set, via: .row, restSeconds: 0, at: now)
        _ = log.finish(workout, at: now.addingTimeInterval(60))
        #expect(TodayStart.resolve(in: context, now: now.addingTimeInterval(120)) == .choose)
    }

    @Test("a rest day offers a choice")
    func restDay() {
        program([.mon, .fri], startOn: now.addingTimeInterval(-2 * 86_400))
        #expect(TodayStart.resolve(in: context, now: now) == .choose)
    }

    @Test("back after weeks away, starts the program again even on a rest day")
    func back() {
        program([.mon, .fri], startOn: now.addingTimeInterval(-30 * 86_400))
        #expect(startedDay() == "Day 2")
    }

    @Test("a program on any days starts the first day still to do")
    func anyDays() {
        program([nil, nil], startOn: now)
        #expect(startedDay() == "Day 1")
    }

    @Test("without a program, starts the workout to do again once there is one")
    func again() throws {
        let log = WorkoutLog(context: context)
        let before = now.addingTimeInterval(-3 * 86_400)
        let workout = log.start(name: "Upper", at: before)
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let set = try #require(entry.orderedSets.first { $0.type != .warmup })
        log.update(set, loadLb: 185, reps: 8)
        log.log(set, via: .row, restSeconds: 0, at: before)
        _ = log.finish(workout, at: before.addingTimeInterval(600))
        guard case .again(let next) = TodayStart.resolve(in: context, now: now) else {
            Issue.record("nothing offered again")
            return
        }
        #expect(next.workoutID == workout.id)
    }

    @Test("without a program or a workout, starts an empty one")
    func noProgram() {
        #expect(TodayStart.resolve(in: context, now: now) == .empty)
    }
}
