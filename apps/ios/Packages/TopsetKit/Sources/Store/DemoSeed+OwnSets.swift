import Contracts
import Foundation
import SwiftData
import Training

/// A lifter whose log can tell how many chest sets suit them: six weeks on 8,
/// six on 12 and seven on 16, with the bench climbing fastest on 12. The
/// program on now has 16.
extension DemoSeed {
    static func findOwnSets(for athlete: Athlete, in context: ModelContext, at now: Date) {
        athlete.goal = .muscle
        let calendar = Calendar.iso
        let monday = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        importHistory(chestCSV(before: monday), into: context, at: now)
        // Their level lifts have had a lighter week, so the week that's done asks about chest sets.
        let level = FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.stalledAt != nil })
        for stats in Diagnostics.attempt({ try context.fetch(level) }) ?? [] { stats.stallAnsweredAt = now }
        guard let startOn = calendar.date(byAdding: .day, value: -14, to: monday) else { return }
        ProgramBook(context: context).start(chestProgram, startOn: startOn, at: startOn)
    }

    /// Weeks on each number of chest sets a week, and the pounds the bench goes up in one.
    private static let chestWeeks: [(weeks: Int, sets: Int, climb: Double)] = [(6, 8, 0.4), (6, 12, 1.2), (7, 16, 0.6)]

    private typealias ChestDay = (name: String, offset: Int, lifts: [(id: String, load: Double, sets: Int?)])
    private static let chestDays: [ChestDay] = [
        ("Upper A", 0, [("barbell-bench-press", 185, nil), ("incline-dumbbell-bench-press", 60, nil), row, press]),
        ("Lower A", 1, [("back-squat", 245, 4), ("romanian-deadlift", 205, 3), ("seated-leg-curl", 90, 3)]),
        ("Upper B", 3, [("barbell-bench-press", 185, nil), ("incline-dumbbell-bench-press", 60, nil), row, press]),
        ("Lower B", 4, [("leg-press", 320, 4), ("romanian-deadlift", 205, 3), ("seated-leg-curl", 90, 3)]),
    ]
    private static let row = (id: "barbell-row", load: 155.0, sets: Int?.some(5))
    private static let press = (id: "overhead-press", load: 105.0, sets: Int?.some(3))

    /// Lifts with no number of their own split the week's chest sets over two lifts on two days.
    private static func chestCSV(before monday: Date) -> String {
        var lines = ["started_at,ended_at,workout,exercise,type,load_lb,reps,rpe"]
        var week = -chestWeeks.map(\.weeks).reduce(0, +)
        var bench = 0.0
        for part in chestWeeks {
            for _ in 0..<part.weeks {
                guard let start = Calendar.iso.date(byAdding: .day, value: week * 7, to: monday) else { continue }
                for day in chestDays { lines += chestDay(day, from: start, chest: part.sets / 4, bench: bench) }
                week += 1
                bench += part.climb
            }
        }
        return lines.joined(separator: "\n")
    }

    /// - Parameter start: its week's Monday.
    private static func chestDay(_ day: ChestDay, from start: Date, chest: Int, bench: Double) -> [String] {
        let parts = DateComponents(day: day.offset, hour: 7)
        guard let date = Calendar.iso.date(byAdding: parts, to: start) else { return [] }
        let times = "\(date.formatted(.iso8601)),\(date.addingTimeInterval(62 * 60).formatted(.iso8601))"
        return day.lifts.flatMap { lift -> [String] in
            let climbed = lift.id == "barbell-bench-press" ? bench : 0
            // To the smallest plates, as a lifter loads it.
            let load = HistoryExport.number(((lift.load + climbed) / 2.5).rounded() * 2.5)
            let set = "\(times),\(day.name),\(Catalog.name(lift.id)),working,\(load),8,8"
            return Array(repeating: set, count: lift.sets ?? chest)
        }
    }

    private static var chestProgram: ProgramSpec {
        let weekdays: [Weekday] = [.mon, .tue, .thu, .fri]
        return ProgramSpec(
            name: "Upper Lower", goal: "muscle", weeks: 8, deload: PlanDeload(weeks: [8]),
            days: zip(chestDays, weekdays).map { day, weekday in
                ProgramDay(
                    dayKey: "", name: day.name, weekday: weekday,
                    prescriptions: day.lifts.map { lift in
                        Prescription(
                            slotKey: "", exerciseID: lift.id, sets: lift.sets ?? 4, reps: WireRange(min: 6, max: 10),
                            target: .rpe, rpe: WireRange(min: 8, max: 9), restSeconds: 150)
                    })
            })
    }
}
