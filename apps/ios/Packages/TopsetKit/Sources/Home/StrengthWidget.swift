import Charts
import DesignSystem
import SwiftUI
import Training

/// Am I getting stronger? The est. max of up to three lifts, each a row with
/// its drawing, its change over 12 weeks, a small line and the number. The
/// lifter chooses the lifts; until then they are the three most-trained.
/// Each row opens its lift page.
struct StrengthWidget: View {
    let lifts: [HomeData.Lift]
    let size: WidgetSizeClass
    let onOpen: (String) -> Void

    var body: some View {
        if lifts.isEmpty {
            WidgetTile(
                label: "Est. max", systemImage: "chart.line.uptrend.xyaxis", tint: Palette.accentText,
                size: size, verdict: .neutral("No lifts yet")
            ) {
                EmptyWidgetBody(sentence: "Your est. max on each lift shows here after its first heavy set.")
            }
        } else {
            VStack(alignment: .leading, spacing: 0) {
                Label("Est. max", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.topsetLabel)
                    .foregroundStyle(Palette.ink)
                    .labelStyle(StrengthLabelStyle())
                    .padding(.horizontal, Space.s4)
                    .padding(.top, Space.s4)
                    .padding(.bottom, Space.s1)
                    .accessibilityAddTraits(.isHeader)
                ForEach(Array(lifts.enumerated()), id: \.element.exerciseID) { index, lift in
                    if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4 + 36 + Space.s3) }
                    Button {
                        onOpen(lift.exerciseID)
                    } label: {
                        StrengthRow(lift: lift, line: size != .small)
                    }
                    .buttonStyle(.plain)
                    .zoomSource(HomeRoute.exercise(id: lift.exerciseID).zoomID)
                }
            }
            .padding(.bottom, Space.s2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
        }
    }

    /// Up, down or holding over the window; a first estimate has no change yet.
    static func verdict(_ lift: HomeData.Lift) -> Verdict {
        guard let change = lift.changeLb else { return .neutral("First estimate") }
        let amount = loadLabel(abs(change), whole: true)
        if change >= 2.5 { return .up("+\(amount)") }
        if change <= -2.5 { return .attention("−\(amount)") }
        return .neutral("Holding")
    }
}

/// The card's label: the symbol and the words at Home's label size.
private struct StrengthLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.icon.font(.caption.weight(.bold)).foregroundStyle(Palette.accentText)
            configuration.title
        }
    }
}

/// One lift on the Est. max card: drawing, name and verdict, line, number.
private struct StrengthRow: View {
    let lift: HomeData.Lift
    let line: Bool

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: lift.name).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(2)
                // A lift holding steady says nothing; only a change gets a word.
                let verdict = StrengthWidget.verdict(lift)
                if verdict != .neutral("Holding") { VerdictText(verdict: verdict) }
            }
            .layoutPriority(1)
            Spacer(minLength: Space.s2)
            if line, lift.points.count > 1 {
                StrengthLine(points: lift.points, lineWidth: 2).frame(width: 64, height: 26)
            }
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(verbatim: loadText(lift.e1rmLb, whole: true)).numberStyle(.sm).foregroundStyle(Palette.ink)
                Text(verbatim: WeightUnit.current.symbol).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .lineLimit(1)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: HitTarget.min + Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Opens its lift page"))
    }
}

/// A lift's estimated max over time: a smooth line in the training gradient.
struct StrengthLine: View {
    let points: [Double]
    var lineWidth: CGFloat = 3

    var body: some View {
        Chart(Array(points.enumerated()), id: \.offset) { point in
            LineMark(x: .value("Session", point.offset), y: .value("Est. max", point.element))
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .foregroundStyle(Palette.accentText)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: .automatic(includesZero: false))
        .accessibilityHidden(true)
    }
}
