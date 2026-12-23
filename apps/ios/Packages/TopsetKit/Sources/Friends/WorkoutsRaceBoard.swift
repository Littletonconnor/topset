import Contracts
import DesignSystem
import Store
import SwiftUI

/// A group race: this week's places with points and days, the top 3 and the
/// reader with the people either side, then everyone behind All N people.
struct WorkoutsRaceBoard: View {
    let challenge: ChallengeRecord
    /// This week's places, sorted once, never in `body`.
    private let table: [ChallengeMemberRecord]
    @State private var all = false

    init(challenge: ChallengeRecord, today: String) {
        self.challenge = challenge
        table = ChallengeBoardText.standings(challenge)
    }

    var body: some View {
        let mine = table.firstIndex(where: \.me)
        let shown: [Int?] =
            all ? Array(table.indices) : ChallengeBoardText.shownPlaces(count: table.count, mine: mine)
        VStack(alignment: .leading, spacing: Space.s4) {
            BoardHero(
                number: mine.map { ChallengeBoardText.ordinal($0 + 1) } ?? "–", unit: "this week",
                line: ChallengeBoardText.raceLine(challenge))
            VStack(spacing: 0) {
                ForEach(Array(shown.enumerated()), id: \.offset) { index, place in
                    if index > 0 { Divider().padding(.leading, 68) }
                    if let place {
                        row(place, table[place])
                    } else {
                        Text("···").font(.topsetFootnote).foregroundStyle(Palette.ink2).frame(minHeight: 28)
                            .accessibilityHidden(true)
                    }
                }
                if !all && shown.compactMap({ $0 }).count < table.count {
                    Divider().padding(.leading, Space.s4)
                    Button {
                        all = true
                    } label: {
                        HStack {
                            Text("All \(table.count) people").font(.topsetBody).foregroundStyle(.tint)
                            Spacer()
                        }
                        .padding(.horizontal, Space.s4)
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
            if let week = challenge.lastWeek, !week.places.isEmpty {
                LastWeekPodium(week: week)
            }
            SeasonTable(challenge: challenge)
            Text("300 points for doing your whole plan, shared out by day.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .padding(.horizontal, Space.s1)
        }
    }

    private func row(_ place: Int, _ member: ChallengeMemberRecord) -> some View {
        HStack(spacing: Space.s2) {
            Text(verbatim: "\(place + 1)")
                .font(.topsetFootnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(place == 0 ? Palette.ink : Palette.ink2)
                .frame(minWidth: 20)
                .padding(.leading, Space.s3)
            BoardRow(member: member, line: ChallengeBoardText.days(member)) {
                Text(verbatim: "\(Int((member.score ?? 0).rounded()))")
                    .font(.topsetHeadline)
                    .monospacedDigit()
                    .foregroundStyle(member.me ? Palette.ink : Palette.ink2)
            }
            .padding(.leading, -Space.s4)
        }
    }
}

/// Last week's top 3, the week the league just scored.
struct LastWeekPodium: View {
    let week: LastWeekRecord
    /// Points for a league, distance for a miles race.
    var score: (Double) -> String = { "\(Int($0.rounded()))" }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text(verbatim: ChallengeBoardText.weekOf(week)).font(.topsetHeadline).foregroundStyle(Palette.ink)
            ForEach(Array(week.places.prefix(3).enumerated()), id: \.offset) { _, place in
                HStack(spacing: Space.s3) {
                    Text(verbatim: "\(place.place)")
                        .font(.topsetFootnote.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(place.place == 1 ? Palette.ink : Palette.ink2)
                        .frame(minWidth: 16)
                    FriendFace(id: place.athleteID, name: place.displayName, me: place.me, size: 28)
                    SideBySide {
                        Text(verbatim: place.me ? String(localized: "You") : place.displayName)
                            .font(place.me ? .topsetHeadline : .topsetBody)
                            .foregroundStyle(Palette.ink)
                            .maxLines(1)
                    } trailing: {
                        Text(verbatim: score(place.score))
                            .font(.topsetBody)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }
}

/// The league so far: season points, then weeks won; the top 3 and the
/// reader, the rest behind See all.
struct SeasonTable: View {
    /// Sorted once, never in `body`.
    private let table: [ChallengeMemberRecord]
    private let top: [ChallengeMemberRecord]
    @State private var all = false

    init(challenge: ChallengeRecord) {
        table = ChallengeBoardText.season(challenge)
        top = ChallengeBoardText.seasonShown(table)
    }

    var body: some View {
        let shown = all ? table : top
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Season").font(.topsetHeadline).foregroundStyle(Palette.ink).padding(.horizontal, Space.s1)
            VStack(spacing: 0) {
                ForEach(Array(shown.enumerated()), id: \.offset) { index, member in
                    if index > 0 { Divider().padding(.leading, 68) }
                    BoardRow(member: member, line: ChallengeBoardText.seasonLine(member)) { EmptyView() }
                }
                if shown.count < table.count {
                    Divider().padding(.leading, Space.s4)
                    Button {
                        all = true
                    } label: {
                        HStack {
                            Text("See all").font(.topsetBody).foregroundStyle(.tint)
                            Spacer()
                        }
                        .padding(.horizontal, Space.s4)
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
        }
    }
}
