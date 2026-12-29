import Foundation

extension Catalog {
    /// A lift in a word or two, for under a pin: "Squat", "Bench", "Row".
    public static func shortName(_ id: String) -> String {
        switch id {
        case "back-squat": return String(localized: "Squat")
        case "barbell-bench-press": return String(localized: "Bench")
        case "overhead-press": return String(localized: "Overhead")
        case "romanian-deadlift": return String(localized: "RDL")
        default:
            let name = name(id)
            return ["Barbell ", "Dumbbell ", "Machine ", "Cable "].first(where: name.hasPrefix)
                .map { String(name.dropFirst($0.count)) } ?? name
        }
    }
}
