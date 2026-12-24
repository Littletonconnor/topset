import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Everyone's week, one row each: who, how much of their own plan they have
/// done and their bar, with Cheer beside a friend. The lifter comes first, then
/// whoever trained last. A row opens that person's week. A friend who hides
/// their days has no bar, and their row opens their workout or their page.
struct FriendNewsSection: View {
    /// Friends on the Friends screen before "All friends" takes over.
    static let shown = 4

    let tab: FriendsTabRecord
    let week: FriendsWeek
    /// Every friend and not the lifter, for the whole list.
    var everyone = false
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var cheers = 0
    /// The friend just cheered: a line under their row says where the cheer goes.
    @State private var cheered: String?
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
        .cue(.lightTap, trigger: cheers)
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
            barRow(mine, line: mine.lastLine(), workout: nil)
        }
        ForEach(Array(friends.enumerated()), id: \.element.id) { index, item in
            VStack(spacing: 0) {
                if index > 0 || mine != nil { Divider().padding(.leading, 68) }
                if let bar = week.bar(of: item.id) {
                    barRow(bar, line: item.workout == nil ? nil : item.line(), workout: item.workout)
                } else {
                    plainRow(item)
                }
                if cheered == item.id, item.workout?.cheered == true {
                    CheerWaitsLine(name: item.name).motionTransition(.fade)
                }
            }
        }
    }

    private func barRow(_ bar: PersonBar, line: String?, workout: FriendWorkoutRecord?) -> some View {
        PersonBarRow(bar: bar, line: line, isLink: workout == nil) {
            opened = .week(bar.id)
        } trailing: {
            if let workout { cheerButton(workout, compact: !typeSize.isAccessibilitySize) }
        }
    }

    /// A friend with no bar to show.
    private func plainRow(_ item: FriendNews) -> some View {
        Group {
            if let workout = item.workout {
                SideBySide {
                    Button {
                        opened = .workout(workout)
                    } label: {
                        words(item)
                    }
                    .buttonStyle(.plain)
                } trailing: {
                    cheerButton(workout)
                }
            } else {
                NavigationLink(value: FriendPageRoute(friendID: item.id)) {
                    HStack(spacing: Space.s2) {
                        words(item)
                        Chevron()
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
    }

    private func cheerButton(_ workout: FriendWorkoutRecord, compact: Bool = false) -> some View {
        CheerButton(workout: workout, compact: compact) {
            if !workout.cheered { cheers += 1 }
            Motion.animate(.layout) { cheered = workout.cheered ? nil : workout.athleteID }
            FriendsBook(context: context).toggleCheer(workout, in: tab)
            sync.schedule()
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

/// Where a cheer goes, under a row just cheered.
private struct CheerWaitsLine: View {
    let name: String

    var body: some View {
        Label("\(name) sees it on Today, and before their next workout", systemImage: "hands.clap.fill")
            .font(.topsetFootnote)
            .foregroundStyle(Palette.onAccentTint)
            .padding(Space.s3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.accentTint, in: .rect(cornerRadius: Radius.md))
            .padding(.leading, 68)
            .padding(.trailing, Space.s4)
            .padding(.bottom, Space.s3)
    }
}
