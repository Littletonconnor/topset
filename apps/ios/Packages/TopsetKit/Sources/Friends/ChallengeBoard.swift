import Contracts
import DesignSystem
import Store
import SwiftUI

/// A running challenge's board, drawn for its kind: what it compares, one
/// big number for the reader, and everyone else under it. A workouts duel
/// compares shares of each plan; a lift duel compares pace against each
/// level; a race shows this week's places; a goal shows days done together.
/// Runs keep the member list.
struct ChallengeBoard: View {
    let challenge: ChallengeRecord
    let today: String

    var body: some View {
        switch challenge.kind {
        case .week: WorkoutsDuelBoard(challenge: challenge)
        case .duel: LiftDuelBoard(challenge: challenge)
        case .league: WorkoutsRaceBoard(challenge: challenge, today: today)
        case .goal: WorkoutsTogetherBoard(challenge: challenge, today: today)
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
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                Text(verbatim: number).numberStyle(.xl).foregroundStyle(Palette.ink)
                Text(unit).font(.topsetBody).foregroundStyle(Palette.ink2)
            }
            Text(verbatim: line).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One person on a board: face, name, a line under it and a value on the right.
struct BoardRow<Trailing: View>: View {
    let member: ChallengeMemberRecord
    let line: String?
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: Space.s3) {
            FriendFace(name: member.displayName, me: member.me)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: member.me ? String(localized: "You") : member.displayName)
                    .font(member.me ? .topsetHeadline : .topsetBody)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                if let line {
                    Text(verbatim: line).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: Space.s2)
            trailing
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
    }
}

/// One friend, one week: each person's share of their own plan, and their
/// planned days as discs, done ones filled.
struct WorkoutsDuelBoard: View {
    let challenge: ChallengeRecord

    var body: some View {
        let me = ChallengeBoardText.me(challenge)
        VStack(alignment: .leading, spacing: Space.s4) {
            BoardHero(
                number: ChallengeBoardText.percent(me.flatMap(ChallengeBoardText.share) ?? 0), unit: "of your plan",
                line: ChallengeBoardText.weekLine(challenge))
            VStack(spacing: 0) {
                ForEach(
                    Array(([me].compactMap { $0 } + ChallengeBoardText.others(challenge)).enumerated()), id: \.offset
                ) {
                    index, member in
                    if index > 0 { Divider().padding(.leading, 68) }
                    BoardRow(member: member, line: ChallengeBoardText.days(member)) {
                        PlanDiscs(trained: member.trained ?? 0, planned: member.planned ?? 0)
                    }
                }
            }
            .cardSurface()
        }
    }
}

/// A plan's days as discs: filled for each day done, a ring for each still to do.
struct PlanDiscs: View {
    let trained: Int
    let planned: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<min(planned, 7), id: \.self) { day in
                Circle()
                    .strokeBorder(day < trained ? Color.clear : Palette.ink3, lineWidth: 1.5)
                    .background(Circle().fill(day < trained ? Palette.accent : Color.clear))
                    .frame(width: 10, height: 10)
            }
        }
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
