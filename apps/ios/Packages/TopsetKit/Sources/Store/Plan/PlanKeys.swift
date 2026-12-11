import Contracts
import Foundation

/// Stable keys, made the way the API makes them. A day's key comes from its
/// name ("Push A" → "push-a") and a slot's from its day and place
/// ("push-a.2"). Keys never change once a version has them, so a diff reads
/// "swapped", not "deleted and added", and an AI can address a slot across
/// versions.
public enum PlanKeys {
    static let maxDayKey = 24

    /// "Push A" → "push-a"; "day" when nothing is left.
    public static func slug(_ name: String) -> String {
        let folded = name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).lowercased()
        var slug = ""
        var dash = false
        for character in folded.unicodeScalars {
            if ("a"..."z").contains(character) || ("0"..."9").contains(character) {
                if dash, !slug.isEmpty { slug.append("-") }
                slug.unicodeScalars.append(character)
                dash = false
            } else {
                dash = true
            }
        }
        var trimmed = String(slug.prefix(maxDayKey))
        while trimmed.hasSuffix("-") { trimmed.removeLast() }
        return trimmed.isEmpty ? "day" : trimmed
    }

    /// A key for `name` not in `taken`: "push-a", then "push-a-2".
    public static func freeDayKey(_ name: String, taken: Set<String>) -> String {
        let base = slug(name)
        guard taken.contains(base) else { return base }
        var number = 2
        while true {
            let suffix = "-\(number)"
            let key = String(base.prefix(maxDayKey - suffix.count)) + suffix
            if !taken.contains(key) { return key }
            number += 1
        }
    }

    /// The next slot in a day: one more than the highest number ever used in
    /// it, so a removed slot's key is never given to another exercise.
    public static func nextSlotKey(dayKey: String, taken: Set<String>) -> String {
        var number = 1
        for key in taken {
            let parts = key.split(separator: ".")
            guard parts.count == 2, parts[0] == dayKey, let used = Int(parts[1]) else { continue }
            number = max(number, used + 1)
        }
        return "\(dayKey).\(number)"
    }

    /// Every slot key in some days.
    public static func slotKeys(of days: [ProgramDay]) -> Set<String> {
        Set(days.flatMap { $0.prescriptions.map(\.slotKey) })
    }

    /// Fills the keys a spec left out (an AI's new program, a day just added).
    public static func assigningKeys(_ days: [ProgramDay], keeping earlier: [ProgramDay] = []) -> [ProgramDay] {
        var dayKeys = Set(earlier.map(\.dayKey)).union(days.map(\.dayKey).filter { !$0.isEmpty })
        var slotKeys = slotKeys(of: earlier).union(slotKeys(of: days).filter { !$0.isEmpty })
        return days.map { day in
            var day = day
            if day.dayKey.isEmpty {
                day.dayKey = freeDayKey(day.name, taken: dayKeys)
                dayKeys.insert(day.dayKey)
            }
            for index in day.prescriptions.indices where day.prescriptions[index].slotKey.isEmpty {
                let key = nextSlotKey(dayKey: day.dayKey, taken: slotKeys)
                day.prescriptions[index].slotKey = key
                slotKeys.insert(key)
            }
            return day
        }
    }
}
