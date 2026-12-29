import DesignSystem
import SwiftUI
import Training

/// A session's sets, one row per weight with every set written out:
/// "225 lb × 8, 8, 7" is three sets at 225, so the count reads off the reps.
/// The RPE sits at the end of the row.
struct SetRowsView: View {
    let line: SetLine

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: Space.s3, verticalSpacing: Space.s2) {
            ForEach(Array(line.groups.enumerated()), id: \.offset) { _, group in
                GridRow {
                    weight(group)
                    Text(verbatim: group.rpe ?? "")
                        .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                        .gridColumnAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }

    /// "225 lb × 8, 8, 7", the unit small and quiet.
    private func weight(_ group: SetLine.Group) -> some View {
        let unit = Text(verbatim: group.hasUnit ? " \(WeightUnit.current.symbol)" : "")
            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
        let sets = Text(verbatim: group.load == nil ? group.alone : " × \(group.figures)")
        return Text("\(Text(verbatim: group.load ?? ""))\(unit)\(sets)")
            .font(.system(.body, design: .rounded, weight: .semibold)).monospacedDigit()
            .foregroundStyle(Palette.ink)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var spoken: String {
        line.groups.map { group in
            let unit = group.hasUnit ? " \(WeightUnit.current.symbol)" : ""
            let sets = group.done == 1 ? "1 set" : "\(group.done) sets"
            let done = group.load.map { "\($0)\(unit) × \(group.figures)" } ?? group.alone
            return ["\(done), \(sets)", group.rpe].compactMap { $0 }
                .joined(separator: ", ")
        }
        .joined(separator: "; ")
    }
}
