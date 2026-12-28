import Contracts
import DesignSystem
import SwiftUI
import Training

/// One set of a lift with a weight for each: its number, a box for its percent
/// or weight, a box for its reps, and what a percent comes to at the right. At
/// the largest text sizes the boxes stack, each beside its name.
struct EachSetRow: View {
    let number: Int
    let dose: SetDose
    /// "200 lb", what a percent comes to; nil with no max yet, or when the weight is typed.
    let weight: String?
    /// The last set, when it goes on for as many as the lifter can.
    let pastReps: Bool
    let onChange: (SetDose) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Space.s2) {
                    HStack {
                        badge
                        Spacer()
                        worth
                    }
                    LabeledContent(EachSetHeader.load(isPercent: dose.pct != nil)) { loadBox }
                    LabeledContent("Reps") { repsBox }
                }
            } else {
                EachSetColumns {
                    badge
                } load: {
                    loadBox
                } reps: {
                    repsBox
                } weight: {
                    worth
                }
            }
        }
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
    }

    private var badge: some View {
        Text(verbatim: "\(number)")
            .font(.topsetFootnote.weight(.semibold)).monospacedDigit()
            .foregroundStyle(Palette.ink2)
            .frame(minWidth: 26, minHeight: 26)
            .background(Palette.fillControl, in: .circle)
            .accessibilityLabel(Text("Set \(number)"))
    }

    @ViewBuilder private var worth: some View {
        if let weight {
            Text(verbatim: weight).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                .maxLines(1)
        }
    }

    @ViewBuilder private var loadBox: some View {
        if let pct = dose.pct {
            NumberBox("Percent, set \(number)", shown: decimalText(pct), unit: "%", in: EachSet.percents) {
                var next = dose
                next.pct = $0
                onChange(next)
            }
        } else {
            let unit = WeightUnit.current
            NumberBox(
                "Weight, set \(number)", shown: loadText(dose.loadLb ?? 0), unit: unit.symbol,
                in: 1...unit.fromPounds(1500)
            ) {
                var next = dose
                next.loadLb = $0 / unit.fromPounds(1)
                onChange(next)
            }
        }
    }

    private var repsBox: some View {
        let reps = StartingPlan.range(Bounds(min: dose.reps.min, max: dose.reps.max))
        return NumberBox(
            "Reps, set \(number)", shown: pastReps ? "\(reps)+" : reps, unit: nil, in: EachSet.reps
        ) {
            var next = dose
            next.reps = WireRange(min: $0.rounded(), max: $0.rounded())
            onChange(next)
        }
    }
}

/// "Percent" and "Reps" over the boxes.
struct EachSetHeader: View {
    let isPercent: Bool

    @Environment(\.dynamicTypeSize) private var typeSize

    static func load(isPercent: Bool) -> LocalizedStringKey { isPercent ? "Percent" : "Weight" }

    var body: some View {
        // Stacked boxes each say their own name.
        if !typeSize.isAccessibilitySize {
            EachSetColumns {
                EmptyView()
            } load: {
                Text(Self.load(isPercent: isPercent))
            } reps: {
                Text("Reps")
            } weight: {
                EmptyView()
            }
            .font(.topsetFootnote.weight(.medium)).foregroundStyle(Palette.ink2)
            .accessibilityHidden(true)
        }
    }
}

/// The four columns the header and every row share, so they line up.
private struct EachSetColumns<Number: View, Load: View, Reps: View, Weight: View>: View {
    @ViewBuilder let number: Number
    @ViewBuilder let load: Load
    @ViewBuilder let reps: Reps
    @ViewBuilder let weight: Weight

    @ScaledMetric private var numberWidth: CGFloat = 26
    @ScaledMetric private var weightWidth: CGFloat = 68

    var body: some View {
        HStack(spacing: Space.s2) {
            HStack(spacing: 0) { number }.frame(width: numberWidth)
            HStack(spacing: 0) { load }.frame(maxWidth: .infinity)
            HStack(spacing: 0) { reps }.frame(maxWidth: .infinity)
            HStack(spacing: 0) { weight }.frame(width: weightWidth, alignment: .trailing)
        }
    }
}
