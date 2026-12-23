import Contracts
import DesignSystem
import Store
import SwiftUI

/// A running challenge's board, drawn for its kind: what it compares, one
/// big number for the reader, and everyone else under it. A workouts duel
/// compares shares of each plan; a lift duel compares pace against each
/// level; a race shows this week's places; a goal shows days done together.
/// A miles race shows the places by distance; a miles duel and a miles goal keep the member list.
struct ChallengeBoard: View {
    let challenge: ChallengeRecord
    let today: String

    /// Whether a kind has a board. The other kinds show the plain member list.
    static func draws(_ kind: ChallengeKind) -> Bool {
        kind != .miles && kind != .milesGoal
    }

    var body: some View {
        switch challenge.kind {
        case .week: WorkoutsDuelBoard(challenge: challenge, today: today)
        case .duel: LiftDuelBoard(challenge: challenge)
        case .league: WorkoutsRaceBoard(challenge: challenge, today: today)
        case .goal: WorkoutsTogetherBoard(challenge: challenge, today: today)
        case .both: BothOfUsBoard(challenge: challenge, today: today)
        case .milesRace: MilesRaceBoard(challenge: challenge)
        case .miles, .milesGoal: EmptyView()
        }
    }
}

/// The one big number and the line under it.
struct BoardHero: View {
    let number: String
    let unit: LocalizedStringKey
    let line: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Space.s2) { figure }
                VStack(alignment: .leading, spacing: 0) { figure }
            }
            Text(verbatim: line).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var figure: some View {
        Text(verbatim: number).numberStyle(.xl).foregroundStyle(Palette.ink)
        Text(unit).font(.topsetBody).foregroundStyle(Palette.ink2)
    }
}

/// One person on a board: face, name, a line under it and a value on the right.
struct BoardRow<Trailing: View>: View {
    let member: ChallengeMemberRecord
    let line: String?
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: member.athleteID, name: member.displayName, me: member.me)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: member.me ? String(localized: "You") : member.displayName)
                        .font(member.me ? .topsetHeadline : .topsetBody)
                        .foregroundStyle(Palette.ink)
                        .maxLines(1)
                    if let line {
                        Text(verbatim: line).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                            .maxLines(1)
                    }
                }
            } trailing: {
                trailing
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
    }
}

/// One friend, one week: each person's share of their own plan, and their
/// week Monday to Sunday, the days they trained filled.
struct WorkoutsDuelBoard: View {
    let challenge: ChallengeRecord
    /// You first, then the friend, each with their week: worked out once, never in `body`.
    private let rows: [(member: ChallengeMemberRecord, week: [ChallengeBoardText.WeekDay])]

    init(challenge: ChallengeRecord, today: String) {
        self.challenge = challenge
        rows = ([ChallengeBoardText.me(challenge)].compactMap { $0 } + ChallengeBoardText.others(challenge)).map {
            (member: $0, week: ChallengeBoardText.weekDays($0, today: today))
        }
    }

    var body: some View {
        let me = rows.first?.member.me == true ? rows.first?.member : nil
        VStack(alignment: .leading, spacing: Space.s4) {
            BoardHero(
                number: ChallengeBoardText.percent(me.flatMap(ChallengeBoardText.share) ?? 0), unit: "of your plan",
                line: ChallengeBoardText.weekLine(challenge))
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Divider().padding(.leading, 68) }
                    BoardRow(member: row.member, line: ChallengeBoardText.days(row.member)) {
                        WeekStrip(days: row.week)
                    }
                }
            }
            .cardSurface()
        }
    }
}

/// A week Monday to Sunday as lettered discs: filled for a day trained, a
/// ring for today, faint for a day gone by without a workout or still ahead.
/// At the accessibility text sizes, under the name with the row to itself,
/// the discs and letters are larger.
struct WeekStrip: View {
    let days: [ChallengeBoardText.WeekDay]

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let size: CGFloat = typeSize.isAccessibilitySize ? 30 : 18
        HStack(spacing: 3) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                Text(verbatim: day.letter)
                    .font(.topsetMicro.weight(.semibold))
                    .foregroundStyle(day.trained ? Palette.onAccent : Palette.ink2)
                    .frame(width: size, height: size)
                    .background(
                        Circle().fill(day.trained ? Palette.accent : Palette.fillControl.opacity(day.ahead ? 0 : 1))
                    )
                    .overlay(Circle().strokeBorder(day.today && !day.trained ? Palette.accent : .clear, lineWidth: 1.5))
            }
        }
        .dynamicTypeSize(...(typeSize.isAccessibilitySize ? DynamicTypeSize.accessibility1 : .xLarge))
        .accessibilityHidden(true)
    }
}

/// One friend, one lift: each person's gain set against the usual pace for
/// their level, as a multiple; percent only, never weights.
struct LiftDuelBoard: View {
    let challenge: ChallengeRecord

    var body: some View {
        let me = ChallengeBoardText.me(challenge)
        VStack(alignment: .leading, spacing: Space.s4) {
            BoardHero(
                number: "\(ChallengeText.tenth(me?.score ?? 0))×", unit: "your usual pace",
                line: ChallengeBoardText.duelLine(challenge))
            DuelClimbChart(challenge: challenge)
            VStack(spacing: 0) {
                ForEach(
                    Array(([me].compactMap { $0 } + ChallengeBoardText.others(challenge)).enumerated()), id: \.offset
                ) {
                    index, member in
                    if index > 0 { Divider().padding(.leading, 68) }
                    BoardRow(member: member, line: ChallengeBoardText.duelRow(member)) {
                        Text(verbatim: member.score.map { "\(ChallengeText.tenth($0))×" } ?? "–")
                            .font(.topsetHeadline)
                            .monospacedDigit()
                            .foregroundStyle(member.me ? Palette.ink : Palette.ink2)
                    }
                }
            }
            .cardSurface()
            VStack(alignment: .leading, spacing: Space.s1) {
                Text("What counts").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                Text("Sets of 10 reps or fewer at RPE 8 or harder, measured against your own start.")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink)
            }
            .padding(Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
        }
    }
}
