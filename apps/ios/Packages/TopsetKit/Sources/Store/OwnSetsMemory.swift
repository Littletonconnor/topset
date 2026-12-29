import Contracts
import Foundation
import Training

/// What the lifter said about their own number of sets, kept with their account.
public struct OwnSetsMemory: Codable, Hashable, Sendable {
    /// A number gone back to, with the change-log line that undoes it.
    public struct Taken: Codable, Hashable, Sendable {
        public var programID: String
        public var group: MuscleGroup
        public var sets: Int
        /// Nil for a number the lifter picked over the one their log found.
        public var verdict: OwnSets.Verdict?
        public var at: Date
        var entryID: String
    }

    static let key = "ownSets.memory"
    /// Moves with every answer, so Today knows to look again.
    public static let changedAtKey = "ownSets.changedAt"
    /// "Not now", or a change just made, leaves the muscle alone this long.
    private static let quiet: TimeInterval = 84 * 86_400
    /// The program says what changed until the change has started.
    private static let news: TimeInterval = 7 * 86_400

    var taken: Taken?
    /// When each muscle was last answered.
    var answered: [String: Date] = [:]

    static func read(_ defaults: UserDefaults) -> OwnSetsMemory {
        guard let data = defaults.data(forKey: key) else { return OwnSetsMemory() }
        return Diagnostics.attempt { try JSONDecoder().decode(OwnSetsMemory.self, from: data) } ?? OwnSetsMemory()
    }

    func save(_ defaults: UserDefaults, at date: Date) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(self) }) else { return }
        defaults.set(data, forKey: Self.key)
        defaults.set(date.timeIntervalSince1970, forKey: Self.changedAtKey)
    }

    func quiet(at date: Date) -> [MuscleGroup] {
        answered.filter { date.timeIntervalSince($0.value) < Self.quiet }.compactMap { MuscleGroup(rawValue: $0.key) }
    }

    /// The change a program just had, while it is news.
    static func news(for programID: String, defaults: UserDefaults, at date: Date) -> Taken? {
        read(defaults).taken.flatMap {
            $0.programID == programID && date.timeIntervalSince($0.at) < news ? $0 : nil
        }
    }
}
