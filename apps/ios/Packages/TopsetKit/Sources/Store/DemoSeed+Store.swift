import Contracts
import Foundation
import SwiftData
import Training

/// The lifter in the App Store screenshots: 13 weeks of a four-day program,
/// logged through the app's own workouts, so every weight, record and reason
/// on screen is one Topset worked out. Every day planned before today is done
/// and today's is next, whatever day the screenshots are taken.
extension DemoSeed {
    static func logStoreBlocks(for athlete: Athlete, in context: ModelContext, at now: Date) {
        let calendar = Calendar.iso
        let monday = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let today = calendar.dateComponents([.day], from: monday, to: now).day ?? 0
        let weekdays = trainingDays(including: today)
        _ = Profile(context: context).preferences(of: athlete)
        let book = ProgramBook(context: context)
        let author = Authorship(name: "Claude", reason: claudeReason, accepted: true)
        for (name, start, end) in [("Base strength", -13, -5), ("Strength", -5, 1)] {
            var plan = claudeProgram
            plan.name = name
            for index in plan.days.indices { plan.days[index].weekday = Weekday.allCases[weekdays[index]] }
            guard let startOn = calendar.date(byAdding: .day, value: start * 7, to: monday) else { continue }
            let program = book.start(plan, startOn: startOn, by: author, at: startOn)
            for week in start..<end {
                for (index, day) in (program.current?.plan.days ?? []).enumerated() {
                    let offset = week * 7 + weekdays[index]
                    guard offset < today,
                        let date = calendar.date(byAdding: DateComponents(day: offset, hour: 7), to: monday)
                    else { continue }
                    logDay(day, topReps: !week.isMultiple(of: 2), in: context, at: date)
                }
            }
        }
        context.insert(Proposal(storeDraft(at: now, weekdays: weekdays)))
    }

    /// Four days a week that include today: Mon, Tue, Thu and Fri, with one moved when today isn't among them.
    static func trainingDays(including today: Int) -> [Int] {
        switch today {
        case 2: [0, 1, 2, 4]
        case 5, 6: [0, 1, 3, today]
        default: [0, 1, 3, 4]
        }
    }

    /// Logs a planned day in full: the top of each rep range one week, a rep under it the next.
    private static func logDay(_ day: ProgramDay, topReps: Bool, in context: ModelContext, at date: Date) {
        let log = WorkoutLog(context: context)
        let workout = log.start(day, for: Profile(context: context).current(), at: date)
        for (position, lift) in workout.orderedExercises.enumerated() {
            let first = lift.lastTime == nil ? firstLoads[lift.exerciseID] : nil
            for (index, set) in lift.orderedSets.enumerated() {
                set.completedAt = date.addingTimeInterval(Double(position * 12 + index * 3 + 1) * 60)
                guard set.type == .working else { continue }
                set.loadLb = first ?? set.loadLb
                set.reps = lift.repsMax.map { Int($0) - (topReps ? 0 : 1) } ?? set.reps
                set.rpe = workout.deload ? 6 : min(7 + Double(index), 8)
            }
        }
        _ = log.finish(workout, at: date.addingTimeInterval(62 * 60))
    }

    /// Where each lift without a load in the plan begins, 13 weeks ago.
    private static let firstLoads: [String: Double] = [
        "romanian-deadlift": 185, "seated-leg-press": 270, "seated-leg-curl": 90, "barbell-row": 145,
        "dumbbell-bench-press": 60, "single-arm-cable-rear-delt-fly": 15, "triceps-bar-pushdown": 50,
        "front-squat": 165, "overhead-press": 110, "single-arm-dumbbell-row": 60, "dumbbell-lateral-raise": 15,
        "close-grip-bench-press": 155, "dumbbell-curl": 25,
    ]

    /// Claude's draft of the next block, which passes the fit check.
    static func storeDraft(at now: Date, weekdays: [Int]) -> ProposalRecord {
        var record = nextBlock(at: now)
        guard case .newProgram(let next) = record.payload else { return record }
        var spec = fitting(next)
        for index in spec.days.indices {
            spec.days[index].weekday = Weekday.allCases[weekdays[index]]
            spec.days[index].prescriptions = spec.days[index].prescriptions.map { slot in
                var slot = slot
                if slot.reps == WireRange(min: 4, max: 6) { slot.reps = WireRange(min: 3, max: 5) }
                return slot
            }
        }
        record.payload = .newProgram(spec)
        return record
    }

    /// Claude's program with fewer rows and no front squat, which keeps back inside 10 to 20 sets a week.
    static func fitting(_ program: ProgramSpec) -> ProgramSpec {
        var spec = program
        for index in spec.days.indices {
            let kept = spec.days[index].prescriptions.filter {
                !["single-arm-dumbbell-row", "front-squat"].contains($0.exerciseID)
            }
            spec.days[index].prescriptions = kept.map { slot in
                var slot = slot
                if slot.exerciseID == "barbell-row" { slot.sets = 3 }
                return slot
            }
        }
        return spec
    }
}
