import DesignSystem
import SwiftUI
import Training

/// A session's sets, one row per weight: "225 lb × 8", a small rounded
/// square for each set at that weight (blue when logged, empty up to the most
/// sets any weight had, so the rows line up like a little bar chart), then
/// the RPE at the end of the row.
struct SetRowsView: View {
    let line: SetLine

    /// Past this many sets at one weight the squares give way to a count.
    static let squaresMax = 8

    var body: some View {
        let slots = line.groups.map { max($0.done, Self.count($0)) }.max() ?? 0
        Grid(alignment: .leading, horizontalSpacing: Space.s3, verticalSpacing: Space.s2) {
            ForEach(Array(line.groups.enumerated()), id: \.offset) { _, group in
                GridRow {
                    weight(group)
                    squares(done: group.done, slots: slots)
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

    /// "225 lb × 8", the unit small and quiet.
    private func weight(_ group: SetLine.Group) -> some View {
        let unit = Text(verbatim: group.hasUnit ? " \(WeightUnit.current.symbol)" : "")
            .font(.topsetFootnote).foregroundStyle(Palette.ink3)
        return Text("\(Text(verbatim: group.load ?? ""))\(unit)\(Text(verbatim: " × \(group.reps)"))")
            .font(.system(.body, design: .rounded, weight: .semibold)).monospacedDigit()
            .foregroundStyle(Palette.ink)
            .lineLimit(1)
    }

    @ViewBuilder
    private func squares(done: Int, slots: Int) -> some View {
        if slots > Self.squaresMax {
            Text(verbatim: done == 1 ? "1 set" : "\(done) sets").font(.topsetFootnote).foregroundStyle(Palette.ink2)
        } else {
            HStack(spacing: 3) {
                ForEach(0..<slots, id: \.self) { index in
                    if index < done {
                        RoundedRectangle(cornerRadius: 3).fill(Palette.accent)
                    } else {
                        RoundedRectangle(cornerRadius: 3).strokeBorder(Palette.separator, lineWidth: 1.5)
                    }
                }
                .frame(width: 12, height: 12)
            }
        }
    }

    /// Every set at the weight, logged or not.
    private static func count(_ group: SetLine.Group) -> Int {
        group.figures.split(separator: ",").count
    }

    private var spoken: String {
        line.groups.map { group in
            let unit = group.hasUnit ? " \(WeightUnit.current.symbol)" : ""
            let sets = group.done == 1 ? "1 set" : "\(group.done) sets"
            return ["\(group.load ?? "")\(unit) × \(group.reps), \(sets)", group.rpe].compactMap { $0 }
                .joined(separator: ", ")
        }
        .joined(separator: "; ")
    }
}
