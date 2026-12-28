import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// How a challenge ended: who won, by how much, and what each did in it.
struct RaceResult: Equatable, Identifiable {
    let id: String
    let challengeID: String
    let kind: Race.Kind
    /// The lift it was on, for one lift.
    let exerciseID: String?
    /// "2026-12-21" and "2026-12-27".
    let from: String
    let to: String
    let outcome: ChallengeOutcome
    let me: Race.Side
    /// The one it was against, or with several friends the first of them in the result.
    let friend: Race.Side
    /// Everyone else, when it was with several friends.
    let more: [Race.Side]
    /// "You won", "Jo won", "Maya and Jo won", "It’s a tie".
    let title: String
    /// "by 2.3 mi", "You 52 of 52 sets, Riley 41 of 45", "You +3.2%, Jo +1.9%", "You came 3rd of 4".
    let detail: String
    /// The winner's challenges won against the other, this one with them, and whose
    /// they are: "Your first win against Jo", "Jo has won 3 against you".
    let wins: String?
    /// "Coffee": what it was played for.
    let playingFor: String?
    /// The cup the lifter won with it.
    let trophy: TrophyKind?
    /// Whoever the cup went to, the lifter first; empty for a tie or a game nobody won.
    let winners: [Race.Side]
    /// "Walks and runs", "First to 100 push-ups".
    let name: String
    /// "Jo won Walks and runs": who won and what, in one line.
    let headline: String
    /// How a game ended, for its picture.
    let game: RaceGame

    /// Nil for a result that nobody raced for.
    ///
    /// - Parameter past: every result on the phone, for how often the winner has won.
    init?(_ result: ChallengeResultRecord, past: [ChallengeResultRecord], colors: [String: PlateColor]) {
        let others = result.members.filter { !$0.me }
        guard let kind = Race.Kind(result.kind), let mine = result.members.first(where: \.me), let theirs = others.first
        else { return nil }
        let several = result.several
        let colors = several ? Race.colors(others.map(\.athleteID), known: colors) : colors
        (id, challengeID) = (result.id, result.challengeID)
        self.kind = kind
        exerciseID = result.exerciseID
        (from, to) = (result.from, result.to)
        outcome = result.outcome
        let side = { (member: ResultMemberRecord) in
            // Extra workouts past the plan don't count.
            let planned = max(1, member.planned ?? 1)
            var side = Race.Side(
                id: member.athleteID, name: member.displayName, me: member.me,
                color: colors[member.athleteID] ?? (member.me ? .blue : .red),
                done: min(member.trained ?? 0, planned), planned: planned, metres: member.metres ?? 0)
            if let sets = member.sets, let plan = member.plannedSets, plan > 0 {
                side.sets = Race.Side.Sets(done: min(sets, plan), planned: plan)
            }
            if kind == .minutes { side.minutes = Int(member.score) }
            side.gain = member.gainPct ?? 0
            (side.team, side.headStart) = (member.side, member.headStartM ?? 0)
            side.play = RacePlay(member)
            if kind.isFeat {
                side.best = member.score > 0 ? Int(member.score) : nil
                side.isFirst = member.outcome == .won && side.isThere(kind, aim: RaceAim(result))
            }
            return side
        }
        me = side(mine)
        friend = side(theirs)
        more = others.dropFirst().map(side)
        playingFor = result.playingFor
        trophy = result.trophies.first(where: \.isCup)
        game = RaceGame(result)
        let won = Set(result.members.filter { $0.outcome == .won }.map(\.athleteID))
        winners = ([me, friend] + more).filter { won.contains($0.id) }
        name = RaceText.name(kind, aim: RaceAim(result))
        headline = ChallengeText.outcome(result)
        guard !kind.isGame else {
            title = GameText.title(result)
            detail = ChallengeText.what(result)
            wins = nil
            return
        }
        guard more.isEmpty else {
            let winners = result.members.filter { $0.outcome == .won }
            title = Self.title(result.outcome, winners: winners)
            detail = Self.place(result.outcome, kind: kind, sides: [me, friend] + more)
            wins = nil
            return
        }
        title =
            kind.isFeat
            ? FeatText.title(result.outcome, winner: result.outcome == .won ? me : friend)
            : Self.title(result.outcome, kind: kind, me: me, friend: friend)
        detail =
            kind.isFeat
            ? RaceText.name(kind, aim: game.aim) : Self.detail(result.outcome, kind: kind, me: me, friend: friend)
        // One with several friends that only two finished is nobody's record.
        wins = several || result.outcome == .tied ? nil : Self.wins(result, over: friend, past: past)
    }

    /// "You've won 3 against Jo", counting up to this one.
    private static func wins(
        _ result: ChallengeResultRecord, over friend: Race.Side, past: [ChallengeResultRecord]
    ) -> String {
        let count = past.count { other in
            // One won together is nobody's win over the other.
            Race.Kind(other.kind).map { !$0.isTogether } == true && !other.several && other.to <= result.to
                && other.outcome == result.outcome && other.members.contains { $0.athleteID == friend.id }
        }
        let name = friend.firstName
        guard result.outcome == .won else {
            return count <= 1
                ? String(localized: "\(name)’s first win against you")
                : String(localized: "\(name) has won \(count) against you")
        }
        return count <= 1
            ? String(localized: "Your first win against \(name)")
            : String(localized: "You’ve won \(count) against \(name)")
    }

    var others: [Race.Side] { [friend] + more }
    var sides: [Race.Side] { [me] + others }

    /// The lifter's side pulled against another.
    var hasTeams: Bool { kind == .workouts && !more.isEmpty }
    /// Someone started ahead, so it goes again the same way.
    var hadHeadStart: Bool { sides.contains { $0.headStart > 0 } }

    /// The same length again, from today.
    var again: ChallengeDates {
        let days = ChallengeText.days(from: from, to: to) + 1
        return ChallengeDates(days: days, fewest: kind.fewestDays)
    }

    private static func title(
        _ outcome: ChallengeOutcome, kind: Race.Kind, me: Race.Side, friend: Race.Side
    ) -> String {
        switch outcome {
        case .won: String(localized: "You won")
        case .lost: String(localized: "\(friend.firstName) won")
        case .tied:
            kind == .workouts && me.share == 1
                ? String(localized: "You both finished your plans") : String(localized: "It’s a tie")
        }
    }

    private static func detail(
        _ outcome: ChallengeOutcome, kind: Race.Kind, me: Race.Side, friend: Race.Side
    ) -> String {
        guard kind == .distance || kind == .minutes else {
            let mine = RaceText.figure(me, kind: kind)
            let theirs = RaceText.figure(friend, kind: kind)
            return kind == .workouts && me.sets != nil
                ? String(localized: "You \(mine) sets, \(friend.firstName) \(theirs)")
                : String(localized: "You \(mine), \(friend.firstName) \(theirs)")
        }
        // Won by less than either distance is written to.
        if outcome != .tied, kind == .distance, FriendsText.gap(me.along, past: friend.along) == 0 {
            return String(localized: "by less than 0.1 \(DistanceUnit.long.symbol().rawValue)")
        }
        return outcome == .tied
            ? String(localized: "\(RaceText.figure(me, kind: kind)) each")
            : String(localized: "by \(RaceText.apart(me, friend, kind: kind))")
    }
}
