import Foundation
import Store
import Training

/// How much work one lift gets: hard sets each calendar week (RPE 7 or more,
/// or unrated, as the training summary counts them), the weekly average, and
/// how hard the sets were.
struct WeekSets: Hashable {
    struct Week: Hashable, Identifiable {
        let start: Date
        let sets: Double
        /// The days the lift was done that week, "Mon, Fri".
        let days: [Date]
        var id: Date { start }
    }

    /// Oldest first, every week from the window's first session to this one,
    /// empty weeks included.
    let weeks: [Week]
    /// Hard sets a week over `weeks`.
    let average: Double
    /// Working sets at RPE 7, 8, 9 and 10 in the window.
    let effort: [(rpe: Int, sets: Int)]
    /// Working sets with no RPE in the window.
    let unrated: Int

    static func == (lhs: WeekSets, rhs: WeekSets) -> Bool {
        lhs.weeks == rhs.weeks && lhs.unrated == rhs.unrated && lhs.effort.map(\.sets) == rhs.effort.map(\.sets)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(weeks)
        hasher.combine(unrated)
    }

    init(_ sessions: [ExerciseHistory.Session], since start: Date, now: Date = .now, calendar: Calendar = .iso) {
        let inWindow = sessions.filter { $0.date >= start && $0.date <= now }
        var totals: [Date: (sets: Double, days: [Date])] = [:]
        for session in inWindow {
            guard let week = calendar.dateInterval(of: .weekOfYear, for: session.date)?.start else { continue }
            let sets = session.sets.reduce(0) { $0 + SetMath.hardSetCredit($1) }
            var entry = totals[week] ?? (0, [])
            entry.sets += sets
            let day = calendar.startOfDay(for: session.date)
            if !entry.days.contains(day) { entry.days.append(day) }
            totals[week] = entry
        }
        var weeks: [Week] = []
        if let first = inWindow.map(\.date).min(), var week = calendar.dateInterval(of: .weekOfYear, for: first)?.start,
            let last = calendar.dateInterval(of: .weekOfYear, for: now)?.start
        {
            while week <= last {
                let entry = totals[week]
                weeks.append(Week(start: week, sets: entry?.sets ?? 0, days: (entry?.days ?? []).sorted()))
                guard let next = calendar.date(byAdding: .weekOfYear, value: 1, to: week) else { break }
                week = next
            }
        }
        self.weeks = weeks
        average = weeks.isEmpty ? 0 : weeks.map(\.sets).reduce(0, +) / Double(weeks.count)
        let work = inWindow.flatMap { $0.sets.filter { $0.type != .warmup && SetMath.didWork($0) } }
        effort = (7...10).map { rpe in (rpe, work.filter { $0.rpe.map { Int($0.rounded()) } == rpe }.count) }
        unrated = work.filter { $0.rpe == nil }.count
    }

    /// This week's hard sets: the last week.
    var thisWeek: Double { weeks.last?.sets ?? 0 }

    /// "2.6", "3", "0.5": sets to one decimal, no trailing zero.
    static func setsText(_ sets: Double) -> String {
        decimalText((sets * 10).rounded() / 10)
    }

    /// "Dec 7–13", "Nov 30–Dec 6".
    static func weekText(_ start: Date, calendar: Calendar = .iso) -> String {
        let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
        let sameMonth = calendar.component(.month, from: start) == calendar.component(.month, from: end)
        let from = start.formatted(.dateTime.month(.abbreviated).day())
        let to = sameMonth ? end.formatted(.dateTime.day()) : end.formatted(.dateTime.month(.abbreviated).day())
        return "\(from)\u{2013}\(to)"
    }
}

/// Your muscles this week: for each group the lift works, the hard sets from
/// every lift this week (a secondary muscle counts half), against the band
/// the AI reads too.
struct MuscleWeek: Hashable, Identifiable {
    let group: MuscleGroup
    let sets: Double
    let band: ClosedRange<Double>
    /// "Overhead Press 3 · Lateral Raise 3 · Bench Press 1.5", most first.
    let lifts: String
    var id: MuscleGroup { group }

    /// - Parameters:
    ///   - exercise: the lift whose page this is.
    ///   - done: this week's exercises and their logged sets.
    static func rows(
        for exercise: ExerciseInput, done: [(id: String, name: String, sets: [SetInput])],
        input: (String) -> ExerciseInput?
    ) -> [MuscleWeek] {
        MuscleCredits(exercise).groups.map { group, _ in
            var byLift: [(name: String, sets: Double)] = []
            for entry in done {
                guard let other = input(entry.id),
                    let credit = MuscleCredits(other).groups.first(where: { $0.0 == group })?.1
                else { continue }
                let sets = entry.sets.reduce(0) { $0 + SetMath.hardSetCredit($1) } * credit
                guard sets > 0 else { continue }
                if let index = byLift.firstIndex(where: { $0.name == entry.name }) {
                    byLift[index].sets += sets
                } else {
                    byLift.append((entry.name, sets))
                }
            }
            let ordered = byLift.sorted { $0.sets > $1.sets }
            return MuscleWeek(
                group: group, sets: ordered.map(\.sets).reduce(0, +), band: PlanVolume.range(for: group),
                lifts: ordered.map { "\($0.name) \(WeekSets.setsText($0.sets))" }.joined(separator: " · "))
        }
    }

    /// "Shoulders".
    var name: String { group.rawValue.capitalized }
}

/// Your best reps at each weight you've used, heaviest first, and when.
struct WeightRow: Hashable, Identifiable {
    let loadLb: Double
    let reps: Int
    let date: Date
    var id: Double { loadLb }

    static func rows(_ sessions: [ExerciseHistory.Session], limit: Int = 4) -> [WeightRow] {
        var best: [Double: WeightRow] = [:]
        for session in sessions.reversed() {
            for set in session.sets where set.type != .warmup {
                guard let load = set.loadLb, load > 0, let reps = set.reps, reps > 0 else { continue }
                if reps > (best[load]?.reps ?? 0) {
                    best[load] = WeightRow(loadLb: load, reps: reps, date: session.date)
                }
            }
        }
        return Array(best.values.sorted { $0.loadLb > $1.loadLb }.prefix(limit))
    }
}
