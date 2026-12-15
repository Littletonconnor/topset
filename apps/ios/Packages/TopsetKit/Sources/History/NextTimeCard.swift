import DesignSystem
import Store
import SwiftUI
import Training

/// What the progression rule has you do next time, the same target the
/// workout shows: "100 × 7", and its one line of why.
struct NextTimeCard: View {
    let target: String
    let because: String

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s1) {
                SectionLabel("Next time")
                Text(verbatim: target)
                    .font(.system(.title, design: .rounded, weight: .bold)).monospacedDigit()
                    .foregroundStyle(Palette.ink)
                if !because.isEmpty {
                    Text(verbatim: because)
                        .font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// "100 × 7", "100 × 6–8", or nil before the rule has a load and reps.
    static func target(_ stats: ExerciseStats) -> String? {
        guard let low = stats.nextRepsMin else { return nil }
        let high = stats.nextRepsMax ?? low
        let reps = low == high ? decimalText(low) : "\(decimalText(low))\u{2013}\(decimalText(high))"
        guard let load = stats.nextLoadLb, load > 0 else { return "\(reps) reps" }
        return "\(loadText(load)) × \(reps)"
    }
}

/// Your best reps at each weight, heaviest first: a tick per rep, the
/// weight you lift now bright.
struct WeightRowsCard: View {
    let rows: [WeightRow]

    var body: some View {
        let most = max(rows.map(\.reps).max() ?? 0, 8)
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                HStack(spacing: Space.s3) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(verbatim: loadText(row.loadLb)).font(.system(.headline, design: .rounded, weight: .bold))
                        Text(verbatim: WeightUnit.current.symbol).font(.caption2.weight(.semibold))
                            .foregroundStyle(Palette.ink3)
                    }
                    .monospacedDigit()
                    .frame(width: 64, alignment: .trailing)
                    HStack(spacing: 3) {
                        ForEach(0..<most, id: \.self) { tick in
                            RoundedRectangle(cornerRadius: 3)
                                .fill(tick < row.reps ? Palette.accent : Palette.fillControl)
                                .opacity(tick < row.reps && index > 0 ? 0.45 : 1)
                                .frame(height: 14)
                        }
                    }
                    Text(verbatim: "\(row.reps) · \(row.date.formatted(.dateTime.month(.abbreviated).day()))")
                        .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                        .lineLimit(1).fixedSize()
                }
                .padding(.horizontal, Space.s4)
                .frame(minHeight: HitTarget.min)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    Text(
                        verbatim:
                            "\(loadLabel(row.loadLb)), \(row.reps) reps, \(row.date.formatted(date: .abbreviated, time: .omitted))"
                    ))
            }
        }
        .cardSurface()
    }
}
