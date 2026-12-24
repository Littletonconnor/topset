import Foundation

/// What Today offers a new lifter under the workout, in place of asking it all
/// during setup. Each leaves once it's done, and all of them once the lifter
/// has trained a few times or tapped Hide.
public enum StarterRow: String, CaseIterable, Sendable {
    /// The guide's practice pages.
    case practice
    /// Bring workouts from another app.
    case history
    /// Their gym's plates, dumbbells and machines.
    case gym
    /// Connect the AI they already use.
    case ai

    /// Which rows are finished with, by name, under one key.
    public static let doneKey = "today.starter.done"
    /// By now they know their way round.
    static let settledAfter = 4

    /// The rows to show.
    /// - Parameters:
    ///   - done: what `doneKey` holds.
    ///   - workouts: how many they have finished, brought in from another app or logged.
    ///   - isNew: under a year of lifting, so there is no other app to bring workouts from.
    public static func shown(done: String, workouts: Int, isNew: Bool, hasAI: Bool) -> [StarterRow] {
        guard workouts < settledAfter else { return [] }
        let done = Set(done.split(separator: ",").map(String.init))
        return allCases.filter { row in
            guard !done.contains(row.rawValue) else { return false }
            return switch row {
            case .practice: workouts == 0
            case .history: !isNew
            case .gym: true
            case .ai: !hasAI
            }
        }
    }

    /// `done` with these rows added.
    public static func adding(_ rows: [StarterRow], to done: String) -> String {
        let added = Set(done.split(separator: ",").map(String.init)).union(rows.map(\.rawValue))
        return added.sorted().joined(separator: ",")
    }

    /// The account left this phone: whoever signs up next starts with all of them.
    public static func forget(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: doneKey)
    }
}
