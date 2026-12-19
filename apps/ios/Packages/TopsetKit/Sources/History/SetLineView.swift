import DesignSystem
import SwiftUI
import Training

/// A `SetLine` on screen: the weights bold with a small unit, the reps after
/// them, and the RPE of each set on a quieter line under it. `stacked` puts
/// each weight on its own line, heaviest first, as Last time reads: the top
/// set, then the back-offs under it.
struct SetLineView: View {
    let line: SetLine
    var style: Font.TextStyle = .body
    var stacked = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Group {
                if stacked {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(line.groups.enumerated()), id: \.offset) { _, group in
                            Self.text(group)
                        }
                    }
                } else {
                    sets
                }
            }
            .font(.system(style, design: .rounded, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(Palette.ink)
            .fixedSize(horizontal: false, vertical: true)
            if let rpe = line.rpe {
                Text(verbatim: rpe)
                    .font(.topsetFootnote).monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: [line.text, line.rpe].compactMap { $0 }.joined(separator: ", ")))
    }

    private var sets: Text {
        var text = Text(verbatim: "")
        for (index, group) in line.groups.enumerated() {
            if index > 0 {
                text = Self.join(text, Text(verbatim: SetLine.separator(group)).foregroundStyle(Palette.ink3))
            }
            text = Self.join(text, Self.text(group))
        }
        return text
    }

    /// "100 lb × 6, 6, 5", the unit small and quiet.
    private static func text(_ group: SetLine.Group) -> Text {
        guard let load = group.load else { return Text(verbatim: group.figures) }
        var text = Text(verbatim: load)
        if group.hasUnit {
            let unit = Text(verbatim: " \(WeightUnit.current.symbol)").font(.topsetFootnote)
            text = join(text, unit.foregroundStyle(Palette.ink3))
        }
        return join(text, Text(verbatim: " × \(group.figures)"))
    }

    /// Two runs of styled text as one, the way iOS 26 joins them.
    private static func join(_ first: Text, _ second: Text) -> Text {
        Text("\(first)\(second)")
    }
}

/// "+5 lb" in green with an up arrow for a gain; anything else in grey.
struct ChangeLabel: View {
    let change: SessionChange

    var body: some View {
        HStack(spacing: 2) {
            if change.isUp {
                Image(systemName: "arrow.up").font(.caption2.weight(.bold))
            }
            Text(verbatim: change.text.replacingOccurrences(of: "+", with: change.isUp ? "" : "+"))
        }
        .font(.topsetFootnote.weight(.semibold)).monospacedDigit()
        .foregroundStyle(change.isUp ? Palette.statusUp : Palette.ink2)
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: change.text))
    }
}
