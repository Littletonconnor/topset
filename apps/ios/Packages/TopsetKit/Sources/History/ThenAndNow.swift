import Foundation
import Store
import Training

/// How far a lift has come at one rep count: the first weight you did for
/// those reps, and the heaviest since. The same reps, so the only thing that
/// changed is what is on the bar.
nonisolated struct ThenAndNow: Hashable, Sendable {
    let reps: Int
    let thenLb: Double
    let thenDate: Date
    let nowLb: Double
    let nowDate: Date
    /// The heaviest came in the latest workout, so its plate is gold.
    let isNew: Bool

    /// Days between the two before they tell a story.
    static let apart = 28.0
    /// How recent the heaviest must be, counted back from the latest workout.
    static let recent = 90.0

    init?(_ history: ExerciseHistory) {
        let light = history.lightIDs
        let sessions = history.sessions.filter { !light.contains($0.id) }
        guard let latest = sessions.first?.date else { return nil }
        var first: [Int: Mark] = [:]
        var best: [Int: Mark] = [:]
        for session in sessions.reversed() {
            for (reps, load) in Self.tops(session.sets) {
                let mark = Mark(load: load, date: session.date)
                if first[reps] == nil { first[reps] = mark }
                if load > best[reps]?.load ?? 0 { best[reps] = mark }
            }
        }
        let stories = first.compactMap { reps, then -> (reps: Int, then: Mark, now: Mark)? in
            guard let now = best[reps], now.load > then.load,
                now.date.timeIntervalSince(then.date) >= Self.apart * 86_400,
                latest.timeIntervalSince(now.date) <= Self.recent * 86_400
            else { return nil }
            return (reps, then, now)
        }
        // The biggest climb, and the heavier one of two alike.
        guard
            let top = stories.max(by: {
                ($0.now.load - $0.then.load, $0.now.load, $0.reps) < ($1.now.load - $1.then.load, $1.now.load, $1.reps)
            })
        else { return nil }
        reps = top.reps
        thenLb = top.then.load
        thenDate = top.then.date
        nowLb = top.now.load
        nowDate = top.now.date
        isNew = top.now.date == latest
    }

    private struct Mark {
        let load: Double
        let date: Date
    }

    /// The heaviest working set at each rep count.
    private static func tops(_ sets: [SetInput]) -> [Int: Double] {
        sets.reduce(into: [:]) { tops, set in
            guard set.type.isWork, let reps = set.reps, reps > 0, let load = set.loadLb, load > 0 else { return }
            tops[reps] = max(tops[reps] ?? 0, load)
        }
    }

    /// "50 lb more for the same 6 reps".
    var gain: String {
        let more = loadLabel(nowLb - thenLb)
        return reps == 1
            ? String(localized: "\(more) more for one rep")
            : String(localized: "\(more) more for the same \(reps) reps")
    }

    /// "Jul 12", or "Jul 12, 2025" once it isn't this year.
    static func day(_ date: Date, now: Date = .now) -> String {
        let style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        let thisYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
        return date.formatted(thisYear ? style : style.year())
    }
}
