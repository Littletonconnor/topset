import Contracts
import DesignSystem
import Store
import SwiftUI

/// Everyone the lifter trains with, four ways: challenges won, who holds each
/// record, the weeks each finished their plan, and new bests. Each way opens
/// with how the lifter stands and one picture of it.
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

    @State private var part = ScreenTour.page(in: "leaderboard").flatMap(Part.init(rawValue:)) ?? .trophies
    @State private var starting: RaceStart?

    var body: some View {
        LeadersReader(sync: sync) { leaders in
            // Read as the page draws, so the words' ink is the ink of the sky behind them.
            page(leaders, light: TrailLight(at: .now))
                .safeAreaBar(edge: .bottom) { button(leaders) }
        }
        .toolbar(.hidden, for: .tabBar)
        .sheet(item: $starting) { RaceStartSheet(start: $0, sync: sync) }
        .cue(.selection, trigger: part)
    }

    @ViewBuilder
    private func page(_ leaders: Leaders, light: TrailLight) -> some View {
        switch part {
        case .trophies:
            LeaderPage(title: title, light: light, backdrop: .land(LeaderTrophies.Sky.stage(leaders.trophies))) {
                picker
                LeaderTrophies.Sky(ranked: leaders.trophies, light: light)
            } rest: {
                if LeaderGap(leaders.trophies) == .open {
                    FirstWins { starting = RaceStart(friendID: onlyFriend(leaders)?.id, kind: $0) }
                } else {
                    LeaderTrophies(ranked: leaders.trophies)
                }
            }
        case .records:
            let isOpen = leaders.records.isEmpty
            LeaderPage(
                title: title, light: light,
                backdrop: isOpen
                    ? .lift("back-squat") : .land(.init(foot: 0, sun: .init(x: 0.5, y: 0.9), radius: 0.12)),
                isNamedOnceScrolled: false
            ) {
                picker
                LeaderHeadline(
                    measure: LeaderText.recordsMeasure, title: RecordText.headline(leaders.records), light: light
                )
                .padding(.bottom, isOpen ? LeaderHeadline.overLifter : Space.s6)
            } rest: {
                LeaderRecords(records: leaders.records, light: light)
            }
        case .weeks:
            LeaderPage(
                title: title, light: light, backdrop: .land(.init(foot: LeaderWeeks.foot, sun: .init(x: 0.5, y: 0.66)))
            ) {
                picker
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
                backdrop: .land(.init(foot: BestStack.foot, sun: .init(x: 0.5, y: 0.66)))
            ) {
                picker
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

    private var picker: some View {
        Picker("Show", selection: $part) {
            ForEach(Part.allCases, id: \.self) { Text(verbatim: $0.name).tag($0) }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, Space.s4)
    }

    /// What to do about it: train, or challenge someone.
    @ViewBuilder
    private func button(_ leaders: Leaders) -> some View {
        if isTraining(leaders), let start = starts.workout {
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
    private func isTraining(_ leaders: Leaders) -> Bool {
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
