import Foundation

extension Catalog {
    /// A lift in a word or two, for under a pin: "Squat", "Bench", "Cable Row". The end of a name says which lift it
    /// is, so a long one loses its start: "Underhand Seated Cable Row" is "Cable Row".
    public static func shortName(_ id: String) -> String {
        switch id {
        case "back-squat": return String(localized: "Squat")
        case "barbell-bench-press": return String(localized: "Bench")
        case "overhead-press": return String(localized: "Overhead")
        case "romanian-deadlift": return String(localized: "RDL")
        default: return short(name(id))
        }
    }

    /// The short name where it fits on one line under a pin, or else the lift alone: "Reverse-Grip Pulldown" is
    /// "Pulldown".
    public static func oneLineName(_ id: String) -> String { oneLine(shortName(id)) }

    static func oneLine(_ short: String) -> String {
        short.count <= 14 ? short : short.split(separator: " ").last.map(String.init) ?? short
    }

    private static let gear = Set<Substring>(["Barbell", "Dumbbell", "Machine", "Cable"])
    /// Words that can't start a name.
    private static let joins: Set<Substring> = ["and", "to", "the", "of"]

    static func short(_ name: String) -> String {
        var words = name.split(separator: "(").first?.split(separator: " ") ?? []
        if let first = words.first, words.count > 1, gear.contains(first) { words.removeFirst() }
        // "Face Pull with External Rotation" is a face pull.
        if let with = words.firstIndex(of: "with"), with > 0 { words = Array(words[..<with]) }
        // "Smith Machine Squat" and "Hip Abduction Machine" say as much without it.
        let bare = words.filter { $0 != "Machine" }
        if !bare.isEmpty { words = bare }
        // "Incline Bench Press" as lifters say it.
        if words.count > 2, words.suffix(2) == ["Bench", "Press"] { words.removeLast() }
        var start = max(words.count - 2, 0)
        while start > 0, joins.contains(words[start]) || joins.contains(words[start - 1]) { start -= 1 }
        return words.isEmpty ? name : words[start...].joined(separator: " ")
    }
}
