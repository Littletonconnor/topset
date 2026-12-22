import Charts
import Contracts
import DesignSystem
import SwiftUI

/// A lift duel week by week: the reader's climb in blue, the friend's in
/// grey, and a dashed line for the usual pace at the reader's level. Percent
/// only, never weights.
struct DuelClimbChart: View {
    /// Worked out once when the challenge arrives, never in `body`.
    private let me: ChallengeMemberRecord?
    private let friend: ChallengeMemberRecord?
    private let weeks: Double
    private let mine: [ChallengeBoardText.ClimbPoint]
    private let theirs: [ChallengeBoardText.ClimbPoint]

    init(challenge: ChallengeRecord) {
        me = ChallengeBoardText.me(challenge)
        friend = ChallengeBoardText.others(challenge).first
        weeks = Double(ChallengeBoardText.weeks(challenge))
        mine = me.map(ChallengeBoardText.climb) ?? []
        theirs = friend.map(ChallengeBoardText.climb) ?? []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            chart
                .inFixedShape()
                .frame(height: 140)
                .accessibilityHidden(true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s3) { keys }
                VStack(alignment: .leading, spacing: Space.s1) { keys }
            }
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
            .accessibilityHidden(true)
        }
        .padding(Space.s4)
        .cardSurface()
    }

    @ViewBuilder private var keys: some View {
        key(color: Palette.accent, text: String(localized: "You"))
        if let friend { key(color: Palette.ink2, text: FriendsText.firstName(friend.displayName)) }
        key(color: Palette.ink3, text: ChallengeBoardText.usualLabel(me), dashed: true)
    }

    private var chart: some View {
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
            if friend != nil {
                ForEach(theirs, id: \.self) { point in
                    LineMark(
                        x: .value("Week", point.week), y: .value("Gain", point.gain),
                        series: .value("Who", "friend")
                    )
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .foregroundStyle(Palette.ink2)
                }
            }
            if me != nil {
                ForEach(mine, id: \.self) { point in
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
            Text(verbatim: text).maxLines(1)
        }
    }
}
