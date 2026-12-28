import Foundation

/// What Get set up on Today offers a new lifter, as signing up asks none of it. Each leaves once it's done or hidden, and all but the friend
/// once the lifter has trained a few times.
public enum StarterRow: String, CaseIterable, Identifiable, Sendable {
    /// Send a friend the invite link.
    case friends
    /// What they train for and how long they have lifted.
    case about
    /// Bring workouts from another app.
    case history
    /// The guide's practice pages.
    case practice
    /// Their gym's plates, dumbbells and machines.
    case gym
    /// Connect the AI they already use.
    case ai

    public var id: Self { self }

    /// What decides which of them still help.
    public struct Lifter: Equatable, Sendable {
        /// How many workouts they have finished in Topset.
        var logged: Int
        /// Workouts from another app are here.
        var broughtIn: Bool
        /// Under a year of lifting, so there is no other app to bring workouts from.
        var isNew: Bool
        /// They have said what they train for and how long they have lifted.
        var basicsAnswered: Bool
        var hasFriends: Bool
        var hasAI: Bool

        /// A beginner, or someone who hasn't said and has no workouts to show otherwise.
        var mayBeNew: Bool { isNew || (!basicsAnswered && !broughtIn) }

        public init(logged: Int, broughtIn: Bool, isNew: Bool, basicsAnswered: Bool, hasFriends: Bool, hasAI: Bool) {
            self.logged = logged
            self.broughtIn = broughtIn
            self.isNew = isNew
            self.basicsAnswered = basicsAnswered
            self.hasFriends = hasFriends
            self.hasAI = hasAI
        }
    }

    /// Which are finished with, by name, under one key.
    public static let doneKey = "today.starter.done"
    /// By now they know their way round.
    static let settledAfter = 4

    /// The ones to show.
    /// - Parameter done: what `doneKey` holds.
    public static func shown(done: String, lifter: Lifter) -> [StarterRow] {
        let done = names(done)
        let isSettled = lifter.logged >= settledAfter
        // Someone who may never have lifted sees how a workout goes before anything else.
        let order = lifter.mayBeNew ? [.practice] + allCases.filter { $0 != .practice } : allCases
        return order.filter { row in
            guard !done.contains(row.rawValue) else { return false }
            return switch row {
            case .friends: !lifter.hasFriends
            case .about: !isSettled && !lifter.basicsAnswered
            case .history: !isSettled && !lifter.isNew && !lifter.broughtIn
            case .practice: lifter.logged == 0
            case .gym: !isSettled
            case .ai: !isSettled && !lifter.hasAI
            }
        }
    }

    /// `done` with this one added.
    public static func adding(_ row: StarterRow, to done: String) -> String {
        names(done).union([row.rawValue]).sorted().joined(separator: ",")
    }

    /// `done` without this one, for Undo.
    public static func removing(_ row: StarterRow, from done: String) -> String {
        names(done).subtracting([row.rawValue]).sorted().joined(separator: ",")
    }

    private static func names(_ done: String) -> Set<String> {
        Set(done.split(separator: ",").map(String.init))
    }
}
