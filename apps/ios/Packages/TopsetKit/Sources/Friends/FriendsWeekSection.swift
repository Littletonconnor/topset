import Contracts
import DesignSystem
import SwiftUI

/// This week on Friends: the reader, then each friend, with days
/// trained against their own plan. No ranks: a 3-day plan done reads as
/// well as a 5-day one. Each friend's row opens their page. Past the first
/// five friends, "All friends" opens the whole list.
struct FriendsWeekSection: View {
    static let shown = 5
    let people: [FriendRecord]

    @Environment(\.dynamicTypeSize) private var typeSize

    private var friendCount: Int { people.filter { !$0.me }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("This week")
            VStack(spacing: 0) {
                ForEach(Array(people.prefix(Self.shown + 1).enumerated()), id: \.element.id) { index, person in
                    if index > 0 { Divider().padding(.leading, 68) }
                    if person.me {
                        // A hidden chevron keeps your days in the same column as each friend's.
                        HStack {
                            row(person)
                            Chevron().padding(.trailing, Space.s4).hidden()
                        }
                    } else {
                        NavigationLink(value: FriendPageRoute(friendID: person.athleteID)) {
                            HStack {
                                row(person)
                                Chevron().padding(.trailing, Space.s4)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                if friendCount > Self.shown {
                    Divider().padding(.leading, Space.s4)
                    SeeAllRow(title: String(localized: "All \(friendCount) friends"), route: FriendsListRoute())
                }
            }
            .cardSurface()
        }
    }

    private func row(_ person: FriendRecord) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: person.athleteID, name: person.displayName, me: person.me)
            SideBySide {
                Text(verbatim: person.me ? "You" : person.displayName)
                    .font(person.me ? .topsetHeadline : .topsetBody)
                    .foregroundStyle(Palette.ink)
                    .maxLines(1)
            } trailing: {
                if let week = person.week {
                    VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: Space.s1) {
                        Text(verbatim: FriendsText.week(week) ?? "")
                            .font(.topsetFootnote)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                        WeekDots(week: week)
                    }
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 56)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// One dot per planned day, filled for each trained, in Home's week blue.
/// Days past the plan add a dot, so training more never looks unfinished.
struct WeekDots: View {
    let week: FriendWeekRecord

    var body: some View {
        let total = max(week.planned ?? week.trained, week.trained)
        HStack(spacing: 3) {
            ForEach(0..<min(total, 7), id: \.self) { day in
                Capsule()
                    .fill(day < week.trained ? Palette.accent : Palette.fillControl)
                    .frame(width: 10, height: 6)
            }
        }
        .accessibilityHidden(true)
    }
}
