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
                // Title over detail, so neither wraps beside the other.
                HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                    Image(systemName: "trophy.fill").foregroundStyle(Palette.record).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text(verbatim: next.title).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                        Text(verbatim: next.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: 0)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.s4).padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
        }
        .cardSurface()
    }

    /// Shapes and words, never colour alone. Each shape is drawn like its
    /// mark on the chart; today's set and the est. max are labelled on the
    /// chart itself, so they take no row here.
    private func key(then legend: String?) -> some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
            alignment: .leading, spacing: Space.s1
        ) {
            item(KeyLine(color: Palette.statusUp, dot: true), "Your best")
            if !curve.predicted.isEmpty { item(KeyLine(color: Palette.ink3, dashed: true), "Expected") }
            if !curve.cloud.isEmpty {
                item(Circle().fill(Palette.ink3.opacity(0.4)).frame(width: 8), "Recent sets")
            }
            if let legend { item(KeyLine(color: Palette.ink3, ring: true), legend) }
            if today == nil, curve.next != nil {
                item(
                    Circle().strokeBorder(Palette.record, style: StrokeStyle(lineWidth: 1.5, dash: [2, 1.5]))
                        .frame(width: 10),
                    "Next record"
                )
            }
        }
        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
        .accessibilityHidden(true)
    }

    private func item(_ shape: some View, _ words: String) -> some View {
        HStack(spacing: Space.s2) {
            shape.frame(width: 18, height: 10)
            Text(verbatim: words).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A key's short line, drawn like the chart's: solid or dashed, with a dot
/// or a ring at its middle.
private struct KeyLine: View {
    let color: Color
    var dashed = false
    var dot = false
    var ring = false

    var body: some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: 0, y: 5))
                path.addLine(to: CGPoint(x: 18, y: 5))
            }
            .stroke(color, style: StrokeStyle(lineWidth: dot ? 2.5 : 1.5, lineCap: .round, dash: dashed ? [3, 3] : []))
            if dot { Circle().fill(color).frame(width: 7, height: 7) }
            if ring { Circle().strokeBorder(color, lineWidth: 1.5).frame(width: 8, height: 8) }
        }
    }
}
