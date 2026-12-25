import Contracts
import Foundation
import Testing

@testable import Store

/// The last reminders of a lifter who stops training. Monday 7 December 2026 is the program's first day.
extension WorkoutReminderPlanTests {
    private var push: ProgramDay {
        ProgramDay(
            dayKey: "a", name: "Push", weekday: .mon,
            prescriptions: [
                Prescription(
                    slotKey: "a.1", exerciseID: "barbell-bench-press", sets: 4, reps: WireRange(min: 6, max: 8),
                    target: .load(lb: 135), restSeconds: 120)
            ])
    }

    @Test("the usual reminders stop after two weeks away, and one easier workout is offered")
    func comesBackOnce() throws {
        var plan = try plan([.mon, .thu])
        plan.comeback = Comeback(from: at(16, 0), days: [push])
        let found = plan.reminders(now: at(7, 9), trainedToday: false, calendar: calendar)
        #expect(found.map(\.at) == [at(7), at(10), at(14), at(21)])
        #expect(found.last?.day == "Push")
        #expect(found.last?.easyMinutes == ShortWorkout.wholeMinutes(push.eased))
        #expect(found.dropLast().allSatisfy { $0.easyMinutes == nil })
    }

    @Test("once it has been, Topset is quiet")
    func quiet() throws {
        var plan = try plan([.mon, .thu])
        plan.comeback = Comeback(from: at(16, 0), days: [push])
        #expect(plan.reminders(now: at(21, 19), trainedToday: false, calendar: calendar).isEmpty)
        plan.comeback = Comeback(from: at(7, 0), days: [])
        #expect(plan.reminders(now: at(7, 9), trainedToday: false, calendar: calendar).isEmpty)
    }

    @Test("with no program it comes on a training day, with no name when the workout has none")
    func comesBackWithNoProgram() throws {
        var plan = try plan([.mon], training: [.sat])
        plan.program = nil
        let day = ProgramDay(dayKey: "w", name: WorkoutLog.unnamed, weekday: nil, prescriptions: push.prescriptions)
        plan.comeback = Comeback(from: at(8, 0), days: [day])
        let found = plan.reminders(now: at(7, 9), trainedToday: false, calendar: calendar)
        #expect(found.map(\.at) == [at(12)])
        #expect(found.first?.day == nil)
        #expect(found.first?.easyMinutes != nil)
    }
}
