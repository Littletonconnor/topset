import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// What is on one person's bar: the bar, then a line for each workout on it,
/// with Cheer on a friend's newest. A friend's line opens that workout, and
/// their page is one tap away. The lifter's own opens their full bar once it is full.
struct PersonWeekSheet: View {
    let personID: String
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var own = OwnWeek()
    @State private var opened: FriendWorkoutRecord?
    @State private var racing = false
    @State private var full: FullBar?
    @State private var cheers = 0

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }

    var body: some View {
        let monday = FriendsWeek.monday()
        let week = FriendsWeek(tab: tab, own: own, monday: monday, sharesDays: states.first?.sharing.days ?? true)
        NavigationStack {
            ScrollView {
                if let bar = week.bar(of: personID) {
                    VStack(spacing: Space.s4) {
                        heading(bar)
                        LoadedBar(plates: bar.plates, planned: bar.room, leading: 72)
                            .frame(height: 200)
                            .cardSurface()
                            .clipShape(.rect(cornerRadius: Radius.xl))
                        days(PersonDay.all(bar, tab: tab, own: own, monday: monday), of: bar)
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s6)
                }
            }
            .background(Palette.bg)
            .safeAreaBar(edge: .bottom) {
                if let bar = week.bar(of: personID) { dock(bar, week: week, monday: monday) }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                if let bar = week.bar(of: personID), !bar.me {
                    ToolbarItem(placement: .primaryAction) {
                        NavigationLink(value: FriendPageRoute(friendID: bar.id)) {
                            Label("\(bar.name)’s page", systemImage: "person.crop.circle")
                        }
                    }
                }
            }
            .navigationDestination(for: FriendPageRoute.self) { route in
                FriendPageScreen(friendID: route.friendID, sync: sync)
            }
        }
        .onAppear { own = OwnWeek.read(in: context) }
        .sheet(item: $opened) { FriendWorkoutSheet(workout: $0, week: week, sync: sync) }
        .sheet(isPresented: $racing) { RaceStartSheet(start: RaceStart(friendID: personID), sync: sync) }
        .fullScreenCover(item: $full) { FullBarScreen(full: $0) }
        .cue(.lightTap, trigger: cheers)
    }

    private func heading(_ bar: PersonBar) -> some View {
        VStack(spacing: Space.s1) {
            Text(verbatim: bar.title).font(.topsetTitle1).foregroundStyle(Palette.ink)
            Text(verbatim: bar.countOfWorkouts)
                .font(.topsetBody)
                .foregroundStyle(Palette.ink2)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func days(_ days: [PersonDay], of bar: PersonBar) -> some View {
        if !days.isEmpty || bar.left != nil {
            VStack(spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                    if index > 0 { Divider().padding(.leading, Space.s4) }
                    row(day, isNewest: index == days.count - 1, of: bar)
                }
                if let left = bar.left {
                    if !days.isEmpty { Divider().padding(.leading, Space.s4) }
                    Text(verbatim: left)
                        .font(.topsetBody)
                        .foregroundStyle(Palette.ink2)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min, alignment: .leading)
                        .padding(.horizontal, Space.s4)
                }
            }
            .cardSurface()
        }
    }

    private func row(_ day: PersonDay, isNewest: Bool, of bar: PersonBar) -> some View {
        SideBySide {
            if let workout = day.workout, !bar.me {
                Button {
                    opened = workout
                } label: {
                    words(day)
                }
                .buttonStyle(.plain)
            } else {
                words(day)
            }
        } trailing: {
            if isNewest, let workout = day.workout, !bar.me {
                CheerButton(workout: workout) {
                    if !workout.cheered { cheers += 1 }
                    FriendsBook(context: context).toggleCheer(workout, in: tab)
                    sync.schedule()
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
    }

    private func words(_ day: PersonDay) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(1)
            Text(verbatim: FriendsText.day(day.date))
            if let best = day.best {
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    NewBestMark(.star)
                    Text(verbatim: best)
                }
            }
        }
        .font(.topsetFootnote)
        .foregroundStyle(Palette.ink2)
        .frame(maxWidth: .infinity, minHeight: HitTarget.min, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func dock(_ bar: PersonBar, week: FriendsWeek, monday: String) -> some View {
        Group {
            if !bar.me {
                SecondaryButton("Race \(bar.name)", systemImage: "flag.checkered") { racing = true }
            } else if let done = FullBar(week, monday: monday) {
                SecondaryButton("See your full bar") { full = done }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }
}

extension FriendsBook {
    /// Cheers a friend's workout as the lifter, or takes the cheer back.
    func toggleCheer(_ workout: FriendWorkoutRecord, in tab: FriendsTabRecord) {
        guard let me = tab.people.first(where: \.me) else { return }
        toggleCheer(workout, me: CheererRecord(athleteID: me.athleteID, displayName: me.displayName))
    }
}
