import Foundation

/// A workout done again in less time, and the whole one it was cut from, kept
/// on this phone: the next time it comes round it is whole again.
struct ShortMemory {
    static let key = "shortWorkouts.wholeByID"
    /// The workout running now, when it repeats another: "new id, old id".
    static let runningKey = "shortWorkouts.running"
    /// Enough for a rotation's worth many times over.
    static let limit = 50

    let defaults: UserDefaults

    init(_ defaults: UserDefaults = .standard) { self.defaults = defaults }

    /// The whole workout behind one that was cut, or the same id.
    func whole(_ id: String) -> String { (defaults.dictionary(forKey: Self.key) as? [String: String])?[id] ?? id }

    /// Notes which workout a new one repeats.
    func repeats(_ id: String, of past: String) { defaults.set([id, whole(past)], forKey: Self.runningKey) }

    /// The running workout was cut: it stands for the one it repeats.
    func cut(_ id: String) {
        guard let pair = defaults.stringArray(forKey: Self.runningKey), pair.count == 2, pair[0] == id else { return }
        var all = (defaults.dictionary(forKey: Self.key) as? [String: String]) ?? [:]
        // Ids sort by when they were made, so the smallest is the oldest.
        if all.count >= Self.limit, let oldest = all.keys.min() { all[oldest] = nil }
        all[id] = pair[1]
        defaults.set(all, forKey: Self.key)
    }

    /// The cut was undone.
    func undo(_ id: String) {
        var all = (defaults.dictionary(forKey: Self.key) as? [String: String]) ?? [:]
        guard all.removeValue(forKey: id) != nil else { return }
        defaults.set(all, forKey: Self.key)
    }
}
