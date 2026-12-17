import Foundation
import Store
import Training

/// Last time, set by set, worked out once from a lift's history: each set
/// against the same set the session before, and the sentence when set 1 has
/// held for a few sessions. Mid-workout it is today's sets against last
/// time's, then last time's numbers for the sets still to do. Plain values,
/// so every state is tested without a screen.
nonisolated struct LiftLog: Hashable, Sendable {
    /// One working set of a session, and whether it beat the same set the time before.
    nonisolated struct SetRow: Hashable, Sendable, Identifiable {
        enum State: Hashable, Sendable {
            /// Logged. `beat`: more weight, or more reps at the same weight, than the set before.
            case done(beat: Bool)
            /// Not logged yet, and the one to do now: last time's numbers.
            case next
            /// Not logged yet, after the next one.
            case later
        }

        let index: Int
        let loadLb: Double?
        let reps: Int?
        let rpe: Double?
        let state: State
        var id: Int { index }
    }

    /// Set 1 the same for several sessions in a row, with what moves it.
    nonisolated struct Held: Hashable, Sendable {
        let loadLb: Double
        let reps: Int
        let sessions: Int
    }

    /// Set 1 held this many sessions or more gets its sentence.
    static let heldFrom = 3

    let lastDate: Date?
    let last: [SetRow]
    let held: Held?

    /// - Parameter today: the sets logged so far in the workout open now: mid-workout only.
    init(_ history: ExerciseHistory, today: [SetInput]? = nil) {
        let light = history.lightIDs
        let working = history.sessions.filter { !light.contains($0.id) }
        let latest = working.first
        lastDate = latest?.date
        let lastSets = latest.map { Self.work($0.sets) } ?? []
        let beforeSets = working.dropFirst().first.map { Self.work($0.sets) }
        if let today {
            last = Self.today(Self.work(today), last: lastSets)
        } else {
            last = Self.compare(lastSets, with: beforeSets)
        }
        held = Self.held(working.map { Self.work($0.sets) })
    }

    /// "Set 1 has been 335 × 7 for 4 sessions. 335 × 8 is the next step."
    var heldText: String? {
        guard let held else { return nil }
        let set = "\(loadText(held.loadLb)) × \(held.reps)"
        return
            "Set 1 has been \(set) for \(held.sessions) sessions. \(loadText(held.loadLb)) × \(held.reps + 1) is the next step."
    }
}

nonisolated extension LiftLog {
    /// Builds the log off the main actor.
    @concurrent
    static func make(_ history: ExerciseHistory, today: [SetInput]? = nil) async -> LiftLog {
        LiftLog(history, today: today)
    }

    /// Working sets with a load and reps, in order.
    static func work(_ sets: [SetInput]) -> [SetInput] {
        sets.filter { $0.type != .warmup && ($0.reps ?? 0) > 0 }
    }

    /// More weight, or more reps at the same weight.
    static func beats(_ set: SetInput, _ other: SetInput?) -> Bool {
        guard let other else { return false }
        let load = set.loadLb ?? 0
        let otherLoad = other.loadLb ?? 0
        return load > otherLoad || (load == otherLoad && (set.reps ?? 0) > (other.reps ?? 0))
    }

    static func compare(_ sets: [SetInput], with before: [SetInput]?) -> [SetRow] {
        sets.enumerated().map { index, set in
            let previous = before.flatMap { index < $0.count ? $0[index] : nil }
            return SetRow(
                index: index, loadLb: set.loadLb, reps: set.reps, rpe: set.rpe,
                state: .done(beat: beats(set, previous)))
        }
    }

    /// Today's sets so far against last time's, then last time's numbers for
    /// the sets still to do: the first of them is next.
    static func today(_ logged: [SetInput], last: [SetInput]) -> [SetRow] {
        let count = max(logged.count, last.count)
        return (0..<count).map { index in
            if index < logged.count {
                let set = logged[index]
                let previous = index < last.count ? last[index] : nil
                return SetRow(
                    index: index, loadLb: set.loadLb, reps: set.reps, rpe: set.rpe,
                    state: .done(beat: beats(set, previous)))
            }
            let set = last[index]
            return SetRow(
                index: index, loadLb: set.loadLb, reps: set.reps, rpe: nil,
                state: index == logged.count ? .next : .later)
        }
    }

    /// Set 1 the same weight and reps for the latest `heldFrom` sessions or more.
    static func held(_ sessions: [[SetInput]]) -> Held? {
        guard let first = sessions.first?.first, let load = first.loadLb, let reps = first.reps else { return nil }
        let run = sessions.prefix { $0.first?.loadLb == load && $0.first?.reps == reps }.count
        return run >= heldFrom ? Held(loadLb: load, reps: reps, sessions: run) : nil
    }
}
