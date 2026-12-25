import Contracts
import Foundation

/// A new lifter's first four weeks: three workouts a week, weight going up on
/// most lifts, reps on one and nothing yet on another.
extension DemoSeed {
    /// Each lift's weight by week and its reps by week.
    private static let firstLifts: [(name: String, loads: [Double], reps: [Int])] = [
        ("Leg Press", [140, 150, 160, 170], [10, 10, 10, 10]),
        ("Machine Chest Press", [60, 65, 75, 80], [10, 10, 10, 10]),
        ("Lat Pulldown", [80, 90, 95, 100], [10, 10, 10, 10]),
        ("Seated Leg Curl", [55, 55, 60, 65], [12, 12, 12, 12]),
        ("Dumbbell Lateral Raise", [10, 10, 10, 10], [10, 11, 12, 13]),
        ("Triceps Bar Pushdown", [30, 30, 30, 30], [12, 12, 12, 12]),
    ]

    /// Monday, Wednesday and Friday for the four weeks before this one, in Topset's export shape.
    static func firstMonth(now: Date) -> String {
        let calendar = Calendar.iso
        let monday = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        var lines = ["started_at,ended_at,workout,exercise,type,load_lb,reps,rpe"]
        for week in 0..<4 {
            for (index, weekday) in [0, 2, 4].enumerated() {
                let offset = DateComponents(day: (week - 4) * 7 + weekday, hour: 18)
                guard let date = calendar.date(byAdding: offset, to: monday) else { continue }
                let started = date.formatted(.iso8601)
                let ended = date.addingTimeInterval(45 * 60).formatted(.iso8601)
                for lift in firstLifts {
                    let load = HistoryExport.number(lift.loads[week])
                    for rpe in ["7", "8", "8"] {
                        lines.append(
                            "\(started),\(ended),Full Body \(["A", "B", "C"][index]),\(lift.name),working,\(load),\(lift.reps[week]),\(rpe)"
                        )
                    }
                }
            }
        }
        return lines.joined(separator: "\n")
    }
}
