import Foundation
import SwiftUI

/// A muscle's weekly sets: its lift, its name, how many sets it gets, and a
/// plate for each one. Under the range it grows on, the sets to add are pale
/// plates and the words say what to aim for; past it, the words do.
public struct MuscleSleeve: View {
    public struct Row: Hashable, Sendable, Identifiable {
        public let name: String
        let exerciseID: String
        let before: Double
        let after: Double
        /// The weekly sets most lifters grow on for this muscle.
        let range: ClosedRange<Double>
        public var id: String { name }

        /// - Parameters:
        ///   - exerciseID: the lift drawn for the muscle.
        ///   - before: the sets it had; nil when nothing moves.
        public init(
            _ name: String, exerciseID: String, before: Double? = nil, after: Double, range: ClosedRange<Double>
        ) {
            self.name = name
            self.exerciseID = exerciseID
            self.before = before ?? after
            self.after = after
            self.range = range
        }
    }

    /// The drawing's side, so a divider can start under the words.
    public static let drawing: CGFloat = 40

    private let row: Row
    private let most: Int

    /// - Parameter most: the most plates any row beside this one holds, so a plate is as wide on each.
    public init(_ row: Row, most: Int) {
        self.row = row
        self.most = most
    }

    public var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(row.exerciseID, size: Self.drawing)
            VStack(alignment: .leading, spacing: Space.s2) {
                SideBySide(alignment: .firstTextBaseline) {
                    Text(verbatim: row.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                } trailing: {
                    Text(verbatim: row.words).font(.topsetFootnote).monospacedDigit()
                        .foregroundStyle(row.isInRange ? Palette.ink2 : Palette.attention)
                }
                SetSleeve(done: Int(row.after), target: row.target, most: most).frame(height: 22)
            }
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: row.spoken))
    }
}

extension MuscleSleeve.Row {
    /// The plates its sleeve has room for: the sets it gets, or the ones to reach its range.
    public var plates: Int { max(Int(after), target) }

    var isInRange: Bool { range.contains(after) }

    /// The range's low end while under it.
    var target: Int { after < range.lowerBound ? Int(range.lowerBound) : 0 }

    /// "12 sets", "8 sets, aim for 10"; "3 → 7 sets" when they move.
    var words: String {
        let sets = Self.sets(after)
        guard before == after else { return String(localized: "\(Self.number(before)) → \(sets)") }
        guard let aim else { return sets }
        return String(localized: "\(sets), aim for \(Self.number(aim))")
    }

    /// "Back, 8.5 sets a week, aim for 10", "Calves, 7 sets a week, was 3".
    var spoken: String {
        let now = String(localized: "\(name), \(Self.sets(after)) a week")
        let was = before == after ? nil : String(localized: "was \(Self.number(before))")
        let toward = aim.map { String(localized: "aim for \(Self.number($0))") }
        return [now, was, toward].compactMap(\.self).joined(separator: ", ")
    }

    /// The near end of the range, from outside it.
    private var aim: Double? {
        if after < range.lowerBound { return range.lowerBound }
        return after > range.upperBound ? range.upperBound : nil
    }

    private static func sets(_ count: Double) -> String {
        count == 1 ? String(localized: "1 set") : String(localized: "\(number(count)) sets")
    }

    /// "24", "24.5".
    private static func number(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0...1))) }
}

/// Several muscles in one card.
public struct MuscleSleeves: View {
    private let rows: [MuscleSleeve.Row]

    public init(_ rows: [MuscleSleeve.Row]) { self.rows = rows }

    public var body: some View {
        let most = Self.most(rows)
        VStack(spacing: 0) {
            ForEach(rows) { row in
                if row.id != rows.first?.id {
                    Divider().padding(.leading, MuscleSleeve.drawing + Space.s3)
                }
                MuscleSleeve(row, most: most).padding(.vertical, Space.s2)
            }
        }
        .padding(.leading, Space.s4)
        .padding(.trailing, Space.s4)
        .padding(.vertical, Space.s1)
        .cardSurface()
    }

    /// The most plates any of the rows holds.
    public static func most(_ rows: [MuscleSleeve.Row]) -> Int { rows.map(\.plates).max() ?? 0 }
}

#Preview {
    MuscleSleeves([
        .init("Chest", exerciseID: "barbell-bench-press", after: 12, range: 10...16),
        .init("Shoulders", exerciseID: "overhead-press", after: 8, range: 10...16),
        .init("Calves", exerciseID: "standing-calf-raise", before: 3, after: 7, range: 6...12),
        .init("Back", exerciseID: "barbell-row", after: 20, range: 10...16),
    ])
    .padding()
    .background(Palette.bg)
}
