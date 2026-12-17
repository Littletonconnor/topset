import DesignSystem
import SwiftUI

/// Frequency: "21 of the last 26 weeks", how often and on which day, one dot
/// a week in rows of 13 (green done, grey light, a ring off, a number when
/// done more than once), and when last. Nothing taps, so nothing is blue.
struct FrequencyCard: View {
    let weeks: LiftWeeks

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: "\(weeks.trained)").numberStyle(.md).foregroundStyle(Palette.ink)
                    Text(verbatim: weeks.ofWeeks).font(.topsetHeadline).foregroundStyle(Palette.ink2)
                }
                Text(verbatim: weeks.detail).font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, Space.s4).padding(.top, Space.s4)
            dots
                .padding(.horizontal, Space.s4).padding(.top, Space.s3).padding(.bottom, Space.s3)
                .accessibilityHidden(true)
            if let last = weeks.last, let ago = weeks.ago {
                Divider().overlay(Palette.separator)
                HStack(alignment: .firstTextBaseline) {
                    Text("Last time \(Text(verbatim: last).fontWeight(.semibold).foregroundStyle(Palette.ink))")
                    Spacer(minLength: Space.s2)
                    Text(verbatim: ago)
                }
                .font(.topsetBody).foregroundStyle(Palette.ink2)
                .padding(.horizontal, Space.s4).frame(minHeight: HitTarget.min)
            }
        }
        .cardSurface()
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: weeks.spoken))
    }

    /// Every row holds 13 slots, so the dots shrink together on a narrow
    /// phone and stay in columns; a short row leaves its slots empty.
    private var dots: some View {
        Grid(alignment: .leading, horizontalSpacing: Space.s2, verticalSpacing: Space.s2) {
            ForEach(Array(weeks.rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    Text(verbatim: row.month).font(.caption).foregroundStyle(Palette.ink3).fixedSize()
                    HStack(spacing: 4) {
                        ForEach(0..<LiftWeeks.perRow, id: \.self) { index in
                            Group {
                                if index < row.weeks.count { dot(row.weeks[index]) } else { Color.clear }
                            }
                            .aspectRatio(1, contentMode: .fit)
                            .frame(maxWidth: 18)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func dot(_ week: LiftWeeks.Week) -> some View {
        ZStack {
            switch week.kind {
            case .off:
                Circle().strokeBorder(Palette.separator, lineWidth: 1.5)
            case .light, .trained:
                Circle().fill(week.kind == .trained ? Palette.statusUp : Palette.ink3)
                if week.sessions > 1 {
                    Text(verbatim: "\(week.sessions)")
                        .font(.system(.caption2, design: .rounded, weight: .bold)).monospacedDigit()
                        .foregroundStyle(Palette.onAccent).minimumScaleFactor(0.6)
                }
            }
        }
    }
}
