import Foundation

/// Which lifts History's Strength charts show, in order. The lifter's own
/// pick is kept on the phone as ids joined by commas; with none saved, bench
/// press, squat and deadlift come first, then their most recent lifts, up to
/// three. A lift with no est. max never shows.
nonisolated enum StrengthLifts {
    /// The charts a new lifter sees, when they have done these lifts.
    static let defaults = ["barbell-bench-press", "back-squat", "deadlift"]
    /// Charts shown by default.
    static let shownByDefault = 3
    /// The most charts the stack holds.
    static let most = 5
    /// Where the pick is kept.
    static let storageKey = "history.strengthLifts"

    /// The lifts to chart.
    /// - Parameters:
    ///   - saved: the stored pick, "" for none.
    ///   - available: lifts with an est. max, the most recent first.
    static func shown(saved: String, available: [String]) -> [String] {
        let have = Set(available)
        let picked = decode(saved).filter { have.contains($0) }
        if !picked.isEmpty { return Array(picked.prefix(most)) }
        let main = defaults.filter { have.contains($0) }
        let rest = available.filter { !main.contains($0) }
        return Array((main + rest).prefix(shownByDefault))
    }

    static func decode(_ saved: String) -> [String] {
        saved.split(separator: ",").map(String.init).filter { !$0.isEmpty }
    }

    static func encode(_ ids: [String]) -> String {
        ids.joined(separator: ",")
    }

    /// Adds the lift at the end, or takes it out.
    static func toggle(_ id: String, in chosen: [String]) -> [String] {
        guard canToggle(id, in: chosen) else { return chosen }
        return chosen.contains(id) ? chosen.filter { $0 != id } : chosen + [id]
    }

    /// A lift can come off while another stays, and go on while there's room.
    static func canToggle(_ id: String, in chosen: [String]) -> Bool {
        chosen.contains(id) ? chosen.count > 1 : chosen.count < most
    }
}
