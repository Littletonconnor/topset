import Charts
import Contracts
import DesignSystem
import SwiftUI

/// A lift duel week by week: the reader's climb in blue, the friend's in
/// grey, and a dashed line for the usual pace at the reader's level. Percent
/// only, never weights.
struct DuelClimbChart: View {
    let challenge: ChallengeRecord

    var body: some View {
        let me = ChallengeBoardText.me(challenge)
        let friend = ChallengeBoardText.others(challenge).first
        let weeks = Double(ChallengeBoardText.weeks(challenge))
        VStack(alignment: .leading, spacing: Space.s3) {
            chart(me: me, friend: friend, weeks: weeks)
                .frame(height: 140)
                .accessibilityHidden(true)
            HStack(spacing: Space.s3) {
                key(color: Palette.accent, text: String(localized: "You"))
                if let friend { key(color: Palette.ink2, text: FriendsText.firstName(friend.displayName)) }
                key(color: Palette.ink3, text: ChallengeBoardText.usualLabel(me), dashed: true)
            }
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
            .accessibilityHidden(true)
        }
        .padding(Space.s4)
        .cardSurface()
    }

    private func chart(me: ChallengeMemberRecord?, friend: ChallengeMemberRecord?, weeks: Double) -> some View {
        Chart {
            if let usual = me?.usualPct {
                ForEach([0.0, weeks], id: \.self) { week in
                    LineMark(
                        x: .value("Week", week), y: .value("Gain", week / weeks * usual),
                        series: .value("Who", "usual")
                    )
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .foregroundStyle(Palette.ink3)
                }
            }
            if let friend {
                ForEach(ChallengeBoardText.climb(friend), id: \.self) { point in
                    LineMark(
                        x: .value("Week", point.week), y: .value("Gain", point.gain),
                        series: .value("Who", "friend")
                    )
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .foregroundStyle(Palette.ink2)
                }
            }
            if let me {
                ForEach(ChallengeBoardText.climb(me), id: \.self) { point in
                    LineMark(
                        x: .value("Week", point.week), y: .value("Gain", point.gain), series: .value("Who", "me")
                    )
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                    .foregroundStyle(Palette.accent)
                }
            }
        }
        .chartXScale(domain: 0...max(1, weeks))
        .chartXAxis {
            AxisMarks(values: Array(stride(from: 0.0, through: weeks, by: 1))) { value in
                AxisValueLabel { Text(verbatim: "\(Int(value.as(Double.self) ?? 0))") }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing) { value in
                AxisGridLine()
                AxisValueLabel { Text(verbatim: "\(Int(value.as(Double.self) ?? 0))%") }
            }
        }
    }

    private func key(color: Color, text: String, dashed: Bool = false) -> some View {
        HStack(spacing: Space.s1) {
            Path { path in
                path.move(to: CGPoint(x: 0, y: 1))
                path.addLine(to: CGPoint(x: 14, y: 1))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: dashed ? [3, 3] : []))
            .frame(width: 14, height: 2)
            Text(verbatim: text).lineLimit(1)
        }
    }
}
