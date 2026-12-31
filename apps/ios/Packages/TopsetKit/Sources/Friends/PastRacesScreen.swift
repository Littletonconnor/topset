import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Past challenges: the reader's trophy case, then every result of the last
/// year by month, newest first, each as the picture it ended with, who won, in their cup, and everyone's score. A row
/// opens that result's page, and a trophy its story. From a friend's page, only the ones between the two of you.
struct PastRacesScreen: View {
    let sync: SyncService
    var with: ChallengesTogetherRoute?

    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var states: [FriendsState]
    @State private var revealing: RaceResultRoute?
    @State private var story: TrophyCountRecord?
    /// The results under their months, worked out when the results change, never in `body`.
    @State private var lines: [Line] = []
    /// The results people raced for, by id; one with nobody else left in it has none.
    @State private var races: [String: RaceResult] = [:]

    private var challenges: ChallengesRecord { states.first?.challenges ?? .empty }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Space.s3) {
                if with == nil {
                    TrophyCase(trophies: challenges.trophies, title: "Your trophies") { story = $0 }
                }
                // One line each, never a month at a time: every result is a picture, and only those on screen are drawn.
                ForEach(lines) { line in
                    switch line {
                    case .month(let name): SectionLabel(verbatim: name).padding(.top, Space.s5 - Space.s3)
                    case .result(let result): row(result)
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .onChange(of: challenges.past, initial: true) { _, past in
            lines = Self.lines(with.map { friend in past.filter { $0.isBetween(friend.friendID) } } ?? past)
            races = Self.races(past, people: states.first?.tab.people ?? [])
        }
        .sheet(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
        .sheet(item: $story) { trophy in
            TrophyStorySheet(
                kind: trophy.kind, count: trophy.count, past: challenges.past,
                months: states.first?.automatic.wins ?? [], sync: sync)
        }
        .navigationTitle(with.map { "You and \($0.name)" } ?? "Past challenges")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Results grouped by the month they ended ("2026-12", read off the date
    /// string), in the order the server sent them; each month's name is
    /// formatted once.
    static func months(_ past: [ChallengeResultRecord]) -> [(month: String, results: [ChallengeResultRecord])] {
        var groups: [(key: Substring, results: [ChallengeResultRecord])] = []
        for result in past {
            let key = result.to.prefix(7)
            if groups.last?.key == key {
                groups[groups.count - 1].results.append(result)
            } else {
                groups.append((key, [result]))
            }
        }
        return groups.map { group in
            let name = group.results.first.flatMap { LocalDate.date(from: $0.to) }
            return (name.map { $0.formatted(.dateTime.month(.wide).year()) } ?? String(group.key), group.results)
        }
    }

    /// One line of the list: a month's name, or a result under it.
    enum Line: Identifiable {
        case month(String)
        case result(ChallengeResultRecord)

        var id: String {
            switch self {
            case .month(let name): name
            case .result(let result): result.id
            }
        }
    }

    static func lines(_ past: [ChallengeResultRecord]) -> [Line] {
        months(past).flatMap { [.month($0.month)] + $0.results.map(Line.result) }
    }

    static func races(_ past: [ChallengeResultRecord], people: [FriendRecord]) -> [String: RaceResult] {
        let colors = FriendsWeek.colors(people)
        return past.reduce(into: [:]) { $0[$1.id] = RaceResult($1, past: past, colors: colors) }
    }

    private func row(_ result: ChallengeResultRecord) -> some View {
        Button {
            revealing = RaceResultRoute(id: result.id)
        } label: {
            VStack(spacing: 0) {
                if !typeSize.isAccessibilitySize { picture(result).accessibilityHidden(true) }
                rowLabel(result)
            }
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
    }

    /// How it ended, or its lift where nobody else is left in it.
    @ViewBuilder
    private func picture(_ result: ChallengeResultRecord) -> some View {
        if let race = races[result.id] {
            RacePicture(kind: race.kind, sides: race.sides, game: race.game).frame(height: RaceCard.height(race.kind))
        } else {
            LiftScene(result.exerciseID ?? "back-squat", light: TrailLight(at: .now)).frame(height: 118)
        }
    }

    private func rowLabel(_ result: ChallengeResultRecord) -> some View {
        HStack(spacing: Space.s3) {
            if let race = races[result.id], let won = TrophyWon(race) {
                // Several faces are too small to know at this size, and the line beside it says who.
                WinnersCup(won.mark, winners: won.winners.count == 1 ? won.winners.map(\.id) : [], height: 60) {
                    id, size in
                    if let side = won.winners.first(where: { $0.id == id }) { RaceFace(side: side, size: size) }
                }
                .frame(minWidth: 60)
            }
            rowText(result)
            Image(systemName: "chevron.right")
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink3)
        }
        .padding(Space.s4)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func rowText(_ result: ChallengeResultRecord) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: ChallengeText.outcome(result))
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
            Text(verbatim: ChallengeText.scores(result))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .maxLines(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension ChallengeResultRecord {
    /// Whether it was just the lifter and this friend, which is what their page counts.
    func isBetween(_ friendID: String) -> Bool {
        !several && members.count == 2 && members.contains { $0.athleteID == friendID }
    }
}
