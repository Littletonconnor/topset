import Foundation

/// A table of sets under its headings, as apps show them: "SET  LBS  REPS",
/// then "1  185  8". Each number belongs to the heading it stands under.
struct PictureTable {
    private enum Column { case number, previous, load, reps, rpe, rir, other }

    private let columns: [(column: Column, x: Double)]
    private let unit: HistoryFile.Unit

    /// Nil when the row isn't the headings of a table with reps in it.
    init?(headings row: PictureRow, unit: HistoryFile.Unit) {
        // Numbers are in the sets, never the headings.
        guard !row.text.contains(where: \.isNumber) else { return nil }
        var unit = unit
        var found: [(column: Column, x: Double)] = []
        for word in row.words {
            let heading = word.text.lowercased().trimmingCharacters(in: ["(", ")", "+", "-", ":", "."])
            if let named = heading.wholeMatch(of: #/(lb|kg)s?/#) {
                unit = named.1.hasPrefix("k") ? .kilograms : .pounds
                found.append((.load, word.x))
                continue
            }
            switch heading {
            case "set", "#": found.append((.number, word.x))
            case "previous", "last", "prev": found.append((.previous, word.x))
            case "weight", "load": found.append((.load, word.x))
            case "reps", "rep": found.append((.reps, word.x))
            case "rpe": found.append((.rpe, word.x))
            case "rir": found.append((.rir, word.x))
            case "x", "&", "and", "×": continue
            default: found.append((.other, word.x))
            }
        }
        guard found.contains(where: { $0.column == .reps }), found.contains(where: { $0.column == .load }),
            found.filter({ $0.column == .other }).count <= 2
        else { return nil }
        columns = found
        self.unit = unit
    }

    /// The row's set, or nil for a row that is no set of this table.
    func set(in row: PictureRow) -> PictureLog.LoggedSet? {
        var load: Double?
        var reps: Int?
        var rpe: Double?
        // Words are a lift's name, not a set, save for a warm-up's or drop set's letter and a unit.
        let words = row.words.filter { word in word.text.contains(where: \.isLetter) }
        let mark = #/(?i)w|d|f|x|reps|(?:lb|kg)s?/#
        guard words.allSatisfy({ $0.text.contains(where: \.isNumber) || $0.text.wholeMatch(of: mark) != nil }) else {
            return nil
        }
        for word in row.words {
            let digits = word.text.replacing(",", with: ".").filter { $0.isNumber || $0 == "." }
            guard let value = Double(digits), let column = nearest(word.x) else { continue }
            switch column {
            case .load where load == nil: load = value
            case .reps where reps == nil: reps = Int(value)
            case .rpe: rpe = HistoryFile.Builder.rpe(value)
            case .rir: rpe = HistoryFile.Builder.rpeFromRIR(value)
            case .load, .reps, .number, .previous, .other: continue
            }
        }
        guard let reps, (1...100).contains(reps) else { return nil }
        return PictureLog.LoggedSet(
            loadLb: load.flatMap { $0 > 0 ? unit.pounds($0) : nil }, reps: reps, rpe: rpe,
            isWarmup: row.words.first?.text.lowercased() == "w")
    }

    private func nearest(_ x: Double) -> Column? {
        columns.min { abs($0.x - x) < abs($1.x - x) }?.column
    }
}
