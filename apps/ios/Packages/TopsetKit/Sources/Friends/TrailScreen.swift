import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The week's trail, filling the screen: everyone's face as far up the path
/// as they have walked and run since Monday, and one panel with the lifter's
/// distance, who is just ahead and just behind, and Start. When someone has
/// gone past since the last look, the panel says so first.
struct TrailScreen: View {
    let sync: SyncService
    /// Opens Run or walk.
    let onStart: () -> Void

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    /// The week, its words and everyone's names, worked out when the stored tab changes, never in `body`.
    @State private var page = Page()
    /// Who was behind the lifter when they last looked, "2026-12-21|ath_1,ath_2".
    @AppStorage("friends.trail.behind") private var seen = ""
    /// `seen` as it was when the screen opened, so a pass stays up while it is read.
    @State private var before: Set<String> = []
    @State private var panelHeight: CGFloat = 220
    @State private var cheers = 0

    private struct Page {
        var tab = FriendsTabRecord.empty
        var me: String?
        var week = FriendsWeek.empty
        var names: [String: String] = [:]
        var standing = TrailStanding(.empty, me: nil, names: [:])
    }

    var body: some View {
        let page = self.page
        let light = TrailLight(at: .now)
        TrailValley(walkers: page.week.walkers, me: page.me, light: light, covered: panelHeight) {
            walker, size in
            FriendFace(
                id: walker.id, name: page.names[walker.id] ?? "", me: walker.id == page.me, size: size,
                color: page.week.colors[walker.id])
        }
        .clearStatusBar(on: light)
        .ignoresSafeArea()
        .overlay(alignment: .bottom) {
            panel(page.standing, tab: page.tab)
                .padding(.horizontal, Space.s3)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    panelHeight = $0 + Space.s6
                }
        }
        .navigationTitle("This week")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            // In the sky's own ink: the app's is black on a night sky in light mode.
            ToolbarItem(placement: .principal) {
                Text("This week").font(.topsetHeadline).foregroundStyle(light.ink)
            }
        }
        .onAppear {
            before = Self.behind(seen, monday: FriendsWeek.monday())
            read()
        }
        .onChange(of: states.first?.version) { read() }
        .onDisappear { seen = "\(FriendsWeek.monday())|\(page.standing.behind.sorted().joined(separator: ","))" }
        .cue(.lightTap, trigger: cheers)
    }

    private func read() {
        let tab = states.first?.tab ?? .empty
        let me = tab.people.first(where: \.me)?.athleteID
        let week = FriendsWeek(
            tab: tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday(),
            sharesDays: states.first?.sharing.days ?? true)
        let names = Dictionary(tab.people.map { ($0.athleteID, $0.displayName) }) { first, _ in first }
        page = Page(
            tab: tab, me: me, week: week, names: names,
            standing: TrailStanding(week, me: me, names: names, seen: before))
    }

    /// Who was behind on the last look, or no one when that was another week.
    static func behind(_ seen: String, monday: String) -> Set<String> {
        let parts = seen.split(separator: "|", omittingEmptySubsequences: false)
        guard parts.count == 2, parts[0] == monday else { return [] }
        return Set(parts[1].split(separator: ",").map(String.init))
    }

    private func panel(_ standing: TrailStanding, tab: FriendsTabRecord) -> some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                if let passed = standing.passed {
                    pass(passed, tab: tab)
                } else {
                    SideBySide(alignment: .firstTextBaseline) {
                        Text(verbatim: standing.distance).numberStyle(.lg).foregroundStyle(Palette.ink)
                    } trailing: {
                        if let place = standing.place {
                            Text(verbatim: place).font(.topsetBody).foregroundStyle(Palette.ink2)
                        }
                    }
                    Text(verbatim: standing.gaps).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    CardButton("Start a walk or run", systemImage: "figure.walk", action: onStart)
                }
            }
        }
    }

    @ViewBuilder
    private func pass(_ passed: TrailStanding.Pass, tab: FriendsTabRecord) -> some View {
        let outing = tab.latest.first { $0.athleteID == passed.id && $0.metres != nil }
        VStack(alignment: .leading, spacing: Space.s1) {
            Text("\(passed.name) just passed you").font(.topsetTitle3).foregroundStyle(Palette.ink)
            let gap = String(localized: "You’re \(FriendsText.distance(passed.ahead)) behind.")
            Text(verbatim: [outing.map { "\(FriendNews.title($0))." }, gap].compactMap { $0 }.joined(separator: " "))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .combine)
        HStack(spacing: Space.s2) {
            CardButton("Start", systemImage: "figure.walk", action: onStart)
            if let outing {
                CardButton(outing.cheered ? "Cheered" : "Cheer", .gray, systemImage: "hands.clap") {
                    cheer(outing, tab: tab)
                }
            }
        }
    }

    private func cheer(_ workout: FriendWorkoutRecord, tab: FriendsTabRecord) {
        guard let me = tab.people.first(where: \.me) else { return }
        if !workout.cheered { cheers += 1 }
        FriendsBook(context: context).toggleCheer(
            workout, me: CheererRecord(athleteID: me.athleteID, displayName: me.displayName))
        sync.schedule()
    }
}

/// The whole trail, pushed from its picture on Friends.
struct TrailRoute: Hashable {}
