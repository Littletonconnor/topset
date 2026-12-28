import Contracts
import DesignSystem
import Store
import SwiftUI

/// Everyone the lifter trains with, four ways: challenges won, who holds each
/// record, the weeks each finished their plan, and new bests. Each way says
/// what it ranks, then how the lifter stands, over one picture of it.
struct LeaderboardScreen: View {
    let sync: SyncService
    var starts = LeaderStarts()

    enum Part: String, CaseIterable, Hashable {
        case trophies, records, weeks, bests

        var name: String {
            switch self {
            case .trophies: String(localized: "Trophies")
            case .records: String(localized: "Records")
            case .weeks: String(localized: "Consistency")
            case .bests: String(localized: "New bests")
            }
        }
    }

    /// The one tapped.
    @State private var picked = ScreenTour.page(in: "leaderboard").flatMap(Part.init(rawValue:))
    /// The one it opened on, kept so a trophy that arrives behind the page never turns it.
    @State private var opened: Part?
    @State private var starting: RaceStart?

    var body: some View {
        LeadersReader(sync: sync) { leaders in
            // Read as the page draws, so the words' ink is the ink of the sky behind them.
            let part = picked ?? opened ?? Self.first(leaders)
            page(part, leaders, light: TrailLight(at: .now))
                .safeAreaBar(edge: .bottom) { button(part, leaders) }
                .onAppear { opened = opened ?? Self.first(leaders) }
        }
        .toolbar(.hidden, for: .tabBar)
        .sheet(item: $starting) { RaceStartSheet(start: $0, sync: sync) }
        .cue(.selection, trigger: picked)
    }

    /// Trophies once somebody has one; until then the records, which fill from the first workout.
    static func first(_ leaders: Leaders) -> Part { leaders.opensOnRecords ? .records : .trophies }

    @ViewBuilder
    private func page(_ part: Part, _ leaders: Leaders, light: TrailLight) -> some View {
        switch part {
        case .trophies:
            LeaderPage(title: title, light: light, backdrop: .land(LeaderTrophies.Sky.stage(leaders.trophies))) {
                picker(part)
                LeaderTrophies.Sky(ranked: leaders.trophies, light: light)
            } rest: {
                LeaderTrophies(ranked: leaders.trophies)
            }
        case .records:
            let isOpen = leaders.records.isEmpty
            LeaderPage(
                title: title, light: light,
                backdrop: isOpen
                    ? .lift("back-squat") : .land(.init(foot: 0, up: Space.s6, radius: 48)),
                isNamedOnceScrolled: false
            ) {
                picker(part)
                RankHeadline(
                    title: LeaderText.recordsTitle, line: LeaderText.recordsLine(leaders.records), light: light
                )
                .padding(.bottom, isOpen ? LeaderHeadline.overLifter : LeaderHeadline.overLand)
            } rest: {
                LeaderRecords(records: leaders.records, light: light)
            }
        case .weeks:
            LeaderPage(
                title: title, light: light, backdrop: .land(.rack(bars: leaders.weeks.count, foot: LeaderWeeks.foot))
            ) {
                picker(part)
                LeaderWeeks(leaders: leaders, light: light)
            } rest: {
                WeekRules()
                if let hidden = LeaderText.hidden(leaders.people.filter { $0.weeks == nil }, String(localized: "days"))
                {
                    note(hidden).foregroundStyle(Palette.ink2)
                }
            }
        case .bests:
            LeaderPage(
                title: title, light: light,
                backdrop: .land(.stacks(most: leaders.bests.map(\.count).max() ?? 0))
            ) {
                picker(part)
                LeaderBests.Sky(ranked: leaders.bests, light: light)
            } rest: {
                LeaderBests(leaders: leaders)
                if let hidden = LeaderText.hidden(
                    leaders.people.filter { $0.bests == nil }, String(localized: "strength"))
                {
                    note(hidden).foregroundStyle(Palette.ink2)
                }
            }
        }
    }

    private var title: String { String(localized: "Leaderboard") }

    private func note(_ words: String) -> some View {
        Text(verbatim: words).font(.topsetFootnote).multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }

    private func picker(_ part: Part) -> some View {
        Picker("Show", selection: Binding(get: { part }, set: { picked = $0 })) {
            ForEach(Part.allCases, id: \.self) { Text(verbatim: $0.name).tag($0) }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, Space.s4)
    }

    /// What to do about it: train, or challenge someone.
    @ViewBuilder
    private func button(_ part: Part, _ leaders: Leaders) -> some View {
        if isTraining(part, leaders), let start = starts.workout {
            LeaderButton(title: String(localized: "Start workout"), systemImage: "play.fill", action: start)
        } else if let friend = onlyFriend(leaders) {
            LeaderButton(title: String(localized: "Challenge \(friend.name)"), systemImage: "flag.checkered") {
                starting = RaceStart(friendID: friend.id)
            }
        } else {
            LeaderButton(title: String(localized: "New challenge"), systemImage: "flag.checkered") {
                starting = RaceStart()
            }
        }
    }

    /// A workout is what moves it: every finished week and new best, and the first record.
    private func isTraining(_ part: Part, _ leaders: Leaders) -> Bool {
        switch part {
        case .trophies: false
        case .records: leaders.records.isEmpty
        case .weeks, .bests: true
        }
    }

    /// Whom to challenge when there is only one.
    private func onlyFriend(_ leaders: Leaders) -> Leaders.Person? {
        leaders.people.count == 2 ? leaders.people.first { !$0.me } : nil
    }
}
