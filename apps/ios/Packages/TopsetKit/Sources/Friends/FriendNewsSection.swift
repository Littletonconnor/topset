import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Everyone's week, one row each: who, how much of their own plan they have
/// done and their bar. The lifter comes first, then whoever trained last. A row opens that person's week. A friend who hides
/// their days has no bar, and their row opens their workout or their page.
struct FriendNewsSection: View {
    /// Friends on the Friends screen before "All friends" takes over.
    static let shown = 4

    let week: FriendsWeek
    /// Every friend and not the lifter, for the whole list.
    var everyone = false
    let sync: SyncService

    @State private var opened: Opened?

    /// What a row opens over the screen.
    private enum Opened: Identifiable {
        case week(String)
        case workout(FriendWorkoutRecord)

        var id: String {
            switch self {
            case .week(let person): person
            case .workout(let workout): workout.id
            }
        }
    }

    /// The first few friends, or all of them when only one would be left out.
    static func first(_ friends: [FriendNews]) -> [FriendNews] {
        friends.count > shown + 1 ? Array(friends.prefix(shown)) : friends
    }

    var body: some View {
        Group {
            if everyone {
                LazyVStack(spacing: 0) { rows(week.friends, mine: nil) }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    if week.showsBar {
                        Text("Workouts this week")
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                            .padding([.horizontal, .top], Space.s4)
                    }
                    let first = Self.first(week.friends)
                    rows(first, mine: week.bars.first(where: \.me))
                    if first.count < week.friends.count {
                        Divider().padding(.leading, Space.s4)
                        SeeAllRow(
                            title: String(localized: "All \(week.friends.count) friends"), route: FriendsListRoute())
                    }
                }
            }
        }
        .cardSurface()
        .sheet(item: $opened) { opened in
            switch opened {
            case .week(let person): PersonWeekSheet(personID: person, sync: sync)
            case .workout(let workout): FriendWorkoutSheet(workout: workout, week: week, sync: sync)
            }
        }
    }

    @ViewBuilder
    private func rows(_ friends: [FriendNews], mine: PersonBar?) -> some View {
        if let mine {
            barRow(mine, last: mine.lastWorkout())
        }
        ForEach(Array(friends.enumerated()), id: \.element.id) { index, item in
            VStack(spacing: 0) {
                if index > 0 || mine != nil { Divider().padding(.leading, 68) }
                if let bar = week.bar(of: item.id) {
                    barRow(bar, last: item.lastWorkout())
                } else {
                    plainRow(item)
                }
            }
        }
    }

    private func barRow(_ bar: PersonBar, last: [String]) -> some View {
        PersonBarRow(bar: bar, last: last) { opened = .week(bar.id) }
    }

    /// A friend with no bar to show.
    private func plainRow(_ item: FriendNews) -> some View {
        Group {
            if let workout = item.workout {
                Button {
                    opened = .workout(workout)
                } label: {
                    link(item)
                }
            } else {
                NavigationLink(value: FriendPageRoute(friendID: item.id)) {
                    link(item)
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
    }

    private func link(_ item: FriendNews) -> some View {
        HStack(spacing: Space.s2) {
            words(item)
            Chevron()
        }
    }

    private func words(_ item: FriendNews) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: item.id, name: item.friend.displayName, color: week.colors[item.id])
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: item.name).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(1)
                Group {
                    if let line = item.line() { Text(verbatim: line) }
                    if let best = item.best {
                        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                            NewBestMark(.star)
                            Text(verbatim: best)
                        }
                    }
                }
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .maxLines(2)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
