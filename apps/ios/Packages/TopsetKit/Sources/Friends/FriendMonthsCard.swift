import Contracts
import DesignSystem
import SwiftUI

/// A friend's last three months over the lifter's own, week under week, with how many workouts
/// each has done. Someone's own plan is their business, so neither is scored.
struct FriendMonthsCard: View {
    let friend: FriendRecord
    /// The days the friend lifted.
    let days: [String]
    let color: PlateColor
    /// The days the lifter did, this phone's own included.
    let mine: Set<String>
    let monday: String

    private static let dot: CGFloat = 13

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("Last 3 months")
            VStack(alignment: .leading, spacing: Space.s4) {
                person(friend.firstName, weeks: DotWeeks(days: days, monday: monday), color: color)
                VStack(alignment: .leading, spacing: Space.s2) {
                    person(String(localized: "You"), weeks: DotWeeks(days: mine, monday: monday), color: .blue)
                    months
                }
            }
            .padding(Space.s4)
            .cardSurface()
        }
    }

    private func person(_ name: String, weeks: DotWeeks, color: PlateColor) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SideBySide {
                Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink)
            } trailing: {
                Text(verbatim: FriendsText.workouts(weeks.total))
                    .font(.topsetBody)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink)
            }
            WorkoutDots(weeks: weeks, color: color, dot: Self.dot, gap: nil, rows: 4)
        }
        .accessibilityElement(children: .combine)
    }

    /// Each month's name under the week it starts in.
    private var months: some View {
        GeometryReader { space in
            let across = WorkoutDots.across(space.size.width, dot: Self.dot)
            ForEach(DotWeeks.months(monday: monday)) { month in
                Text(verbatim: month.name).fixedSize().offset(x: CGFloat(month.week) * across)
            }
        }
        .font(.topsetFootnote)
        .foregroundStyle(Palette.ink2)
        // Marks on a chart: names in the largest text would run into each other.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .frame(height: 20)
        .accessibilityHidden(true)
    }
}
