import DesignSystem
import SwiftUI
import Training

/// Weights and reps: pick what to compare with (3 months back to the first
/// month), the one sentence that comparison says, the strength curve, a key
/// in shapes and words, and the next record. Mid-workout it drops the
/// comparison and marks today's set instead.
struct StrengthCurveCard: View {
    let curve: StrengthCurve
    /// Today's heaviest set, mid-workout.
    var today: StrengthCurve.Point?
    @State private var compare: StrengthCurve.Compare?

    var body: some View {
        let picked = today == nil ? compare ?? curve.defaultCompare : nil
        let then = picked.flatMap { curve.then[$0] }
        VStack(alignment: .leading, spacing: 0) {
            if today == nil, !curve.options.isEmpty {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text("Compare with").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    Picker(
                        "Compare with",
                        selection: Binding(get: { picked ?? .year }, set: { value in compare = value })
                    ) {
                        ForEach(curve.options) { option in Text(verbatim: option.label).tag(option) }
                    }
                    .pickerStyle(.segmented)
                    if let then { Takeaway(text: then.text, up: then.up) }
                }
                .padding(.horizontal, Space.s4).padding(.top, Space.s4)
            }
            StrengthCurveChart(curve: curve, then: then, today: today)
                .padding(.horizontal, Space.s3).padding(.top, Space.s3)
            key(then: picked.flatMap { then == nil ? nil : $0.legend })
                .padding(.horizontal, Space.s4).padding(.vertical, Space.s3)
            if today == nil, let next = curve.nextText {
                Divider().overlay(Palette.separator)
                HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                    Image(systemName: "trophy.fill").foregroundStyle(Palette.record).accessibilityHidden(true)
                    Text(verbatim: next.title).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                    Text(verbatim: next.detail).font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.s4).padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    /// Shapes and words, never colour alone.
    private func key(then legend: String?) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s3) { keys(legend) }
            VStack(alignment: .leading, spacing: Space.s1) { keys(legend) }
        }
        .font(.topsetFootnote).foregroundStyle(Palette.ink3)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func keys(_ legend: String?) -> some View {
        item(Circle().fill(Palette.statusUp), "Your best at each rep count")
        if !curve.cloud.isEmpty { item(Circle().fill(Palette.ink3.opacity(0.4)), "Sets, last 3 months") }
        if let legend { item(Circle().strokeBorder(Palette.ink3, lineWidth: 1.5), legend) }
        if curve.bests.contains(where: \.isNew) { item(Circle().fill(Palette.record), "New") }
        if today != nil { item(Circle().fill(Palette.ink), "Today") }
    }

    private func item(_ shape: some View, _ words: String) -> some View {
        HStack(spacing: Space.s1) {
            shape.frame(width: 9, height: 9)
            Text(verbatim: words)
        }
    }
}
