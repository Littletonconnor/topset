import Contracts
import DesignSystem
import SwiftUI

/// Everyone's last 13 weeks on one rack, a plate for each week they finished their plan. A bar opens that friend beside you.
struct LeaderWeeks: View {
    let leaders: Leaders
    let light: TrailLight

    /// The ground under the rack, for the months.
    static let foot: CGFloat = 52

    var body: some View {
        let ranked = leaders.weeks
        VStack(spacing: Space.s4) {
            RankHeadline(
                title: LeaderText.weeksTitle, line: LeaderText.weeksLine(LeaderGap(ranked)), light: light)
            VStack(spacing: 0) {
                WeekRack(
                    ranked.map {
                        WeekRackBar(
                            id: $0.id, name: $0.person.name, color: $0.person.color, weeks: $0.person.weeks ?? [])
                    },
                    light: light
                ) { id, size in LeaderFace(person: leaders.person(id), size: size) }
                .overlay { openers(ranked) }
                months.frame(height: Self.foot)
            }
        }
    }

    /// A tap anywhere along a bar, and what VoiceOver reads for it.
    private func openers(_ ranked: [Leaders.Ranked]) -> some View {
        VStack(spacing: 0) {
            ForEach(ranked) { entry in
                let words = Text(verbatim: "\(entry.place), \(entry.person.name)")
                let weeks = Text(verbatim: "\(LeaderText.weeks(entry.count)) of \(QuarterWeeks.count)")
                if entry.person.me {
                    Color.clear.accessibilityElement().accessibilityLabel(words).accessibilityValue(weeks)
                } else {
                    NavigationLink(value: BesideRoute(friendID: entry.id)) {
                        Color.clear.contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(words)
                    .accessibilityValue(weeks)
                }
            }
        }
        .padding(.top, WeekRackBar.head)
    }

    private var months: some View {
        GeometryReader { proxy in
            ForEach(leaders.months) { month in
                Text(verbatim: month.name)
                    .font(.topsetFootnote.weight(.semibold))
                    .inFixedShape()
                    .foregroundStyle(.white)
                    .fixedSize()
                    .frame(width: 0, alignment: .leading)
                    .position(
                        x: WeekRackBar.across(week: month.week, of: QuarterWeeks.count, width: proxy.size.width),
                        y: proxy.size.height / 2)
            }
        }
        .accessibilityHidden(true)
    }
}
