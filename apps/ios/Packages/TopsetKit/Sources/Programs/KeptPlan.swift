import Contracts
import Foundation
import Store

/// A program the lifter hasn't finished: a new one still being built, or edits
/// to one of theirs or an AI's draft. Kept on this phone as it changes, so
/// closing it, or iOS ending the app, never loses a lift they picked.
public struct KeptPlan: Codable, Equatable, Identifiable {
    /// No dot in it: `@AppStorage` misses changes to a key that has one.
    static let key = "keptPlans"

    /// The program's or draft's id; one of its own for a new program.
    public let id: String
    let plan: ProgramSpec
    /// The plan the edits started from; nil for a new program.
    let original: ProgramSpec?
    /// The first week the edits apply to.
    let fromWeek: Int

    /// Keeps this one in place of what was kept for the same program.
    func keep(in defaults: UserDefaults = .standard) {
        var all = Self.all(in: defaults.data(forKey: Self.key))
        guard all[id] != self else { return }
        all[id] = self
        Self.write(all, to: defaults)
    }

    static func kept(_ id: String, in defaults: UserDefaults = .standard) -> KeptPlan? {
        all(in: defaults.data(forKey: key))[id]
    }

    /// New programs waiting to be finished, by name.
    static func newPrograms(in data: Data?) -> [KeptPlan] {
        all(in: data).values.filter { $0.original == nil }
            .sorted { ($0.plan.name, $0.id) < ($1.plan.name, $1.id) }
    }

    /// Saved, thrown away or changed back: there is nothing left to finish.
    static func forget(_ id: String, in defaults: UserDefaults = .standard) {
        var all = Self.all(in: defaults.data(forKey: key))
        guard all.removeValue(forKey: id) != nil else { return }
        write(all, to: defaults)
    }

    /// Everything unfinished, when the lifter signs out or deletes their data.
    public static func forgetAll(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: key)
    }

    private static func all(in data: Data?) -> [String: KeptPlan] {
        guard let data else { return [:] }
        return Diagnostics.attempt { try JSONDecoder().decode([String: KeptPlan].self, from: data) } ?? [:]
    }

    private static func write(_ all: [String: KeptPlan], to defaults: UserDefaults) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(all) }) else { return }
        defaults.set(data, forKey: key)
    }
}
