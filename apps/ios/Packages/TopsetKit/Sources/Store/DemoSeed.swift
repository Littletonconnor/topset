import Contracts
import Foundation
import SwiftData
import Training

/// A lifter three weeks into training, for `pnpm ios:run --seed week3` and
/// screenshots: set up, with an upper/lower split twice a week, every lift
/// up 5 lb a week, a 4-day program Claude built in its fourth week, and
/// Claude's draft of the next block waiting for review.
/// The history is loaded through Import, so it is ordinary history. Debug
/// builds read the `-TopsetSeed week3` launch argument; nothing else calls it.
@MainActor
public enum DemoSeed {
    /// The launch argument's key, as `UserDefaults` reads it.
    public static let key = "TopsetSeed"

    /// Seeds an empty phone. A phone with a lifter on it is left alone.
    public static func apply(_ name: String, to context: ModelContext, now: Date = .now) {
        guard name == "week3", Profile(context: context).current() == nil,
            let file = try? HistoryFile.read(csv(now: now))
        else { return }
        let athlete = Profile(context: context).create(
            name: "Sam", account: .init(email: nil, appleUserID: nil), goal: .strength, experience: .intermediate)
        athlete.setupStep = nil
        HistoryImporter(context: context).apply(file, fileName: "week3 seed", at: now)
        let monday = Calendar.iso.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let start = Calendar.iso.date(byAdding: .day, value: -21, to: monday) ?? monday
        let book = ProgramBook(context: context)
        book.start(
            claudeProgram, startOn: start, by: Authorship(name: "Claude", reason: claudeReason, accepted: true), at: now
        )
        context.insert(Proposal(nextBlock(at: now)))
        try? context.save()
    }

    private static let days: [(name: String, weekday: Int, lifts: [(String, Double, Int)])] = [
        ("Upper", 0, [("Barbell Bench Press", 185, 8), ("Barbell Row", 155, 10), ("Overhead Press", 115, 8)]),
        ("Lower", 3, [("Back Squat", 245, 6), ("Romanian Deadlift", 205, 8), ("Leg Press", 360, 12)]),
    ]

    /// Three finished weeks before this one, as CSV in Topset's export shape.
    static func csv(now: Date, calendar: Calendar = .iso) -> String {
        let monday = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        var lines = ["started_at,ended_at,workout,exercise,type,load_lb,reps,rpe"]
        for week in 0..<3 {
            for day in days {
                let offset = (week - 3) * 7 + day.weekday
                guard let date = calendar.date(byAdding: DateComponents(day: offset, hour: 7), to: monday) else {
                    continue
                }
                let started = date.formatted(.iso8601)
                let ended = date.addingTimeInterval(58 * 60).formatted(.iso8601)
                for (exercise, load, reps) in day.lifts {
                    let weekLoad = HistoryExport.number(load + Double(week * 5))
                    lines.append(
                        "\(started),\(ended),\(day.name),\(exercise),warmup,\(HistoryExport.number(load / 2)),5,")
                    for rpe in ["7", "8", "8.5"] {
                        lines.append("\(started),\(ended),\(day.name),\(exercise),working,\(weekLoad),\(reps),\(rpe)")
                    }
                }
            }
        }
        return lines.joined(separator: "\n")
    }
}
