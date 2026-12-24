import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// A race between the lifter and one friend: on workouts, each against their
/// own plan, or on how far they walk and run. It is what a "week" and a
/// "miles" challenge are to the lifter; the server scores both.
struct Race: Identifiable, Equatable {
    enum Kind: CaseIterable, Hashable {
        case workouts, distance

        var challenge: ChallengeKind { self == .workouts ? .week : .miles }

        init?(_ kind: ChallengeKind) {
            switch kind {
            case .week: self = .workouts
            case .miles: self = .distance
            case .duel, .league, .goal, .milesGoal, .milesRace, .both: return nil
            }
        }
    }

    /// Where it stands: the lifter owes an answer, the friend does, or it is on.
    enum Stage { case asked, sent, on }

    /// One of the two, with what they have done in it.
    struct Side: Equatable, Identifiable {
        let id: String
        let name: String
        let me: Bool
        let color: PlateColor
        var done = 0
        var planned = 3
        /// Workouts with a new best, for their gold bands.
        var bests = 0
        var metres: Double = 0

        var firstName: String { FriendsText.firstName(name) }
        /// How full their own bar is, 0 to 1.
        var share: Double { planned > 0 ? min(1, Double(done) / Double(planned)) : 0 }

        /// Their plates, new bests on the outside.
        var plates: [LoadedBar.Plate] {
            (0..<done).map { LoadedBar.Plate(color: color, name: firstName, gold: $0 >= done - bests) }
        }
    }

    let id: String
    let kind: Kind
    let stage: Stage
    let me: Side
    let friend: Side
    /// "2026-12-21" and "2026-12-27".
    let from: String
    let to: String
}

extension Race {
    /// Nil for the kinds of challenge that are not races between two people.
    init?(_ challenge: ChallengeRecord, week: FriendsWeek) {
        guard let kind = Kind(challenge.kind), let mine = challenge.members.first(where: \.me),
            let theirs = challenge.members.first(where: { !$0.me })
        else { return nil }
        id = challenge.id
        self.kind = kind
        stage = challenge.state == .running ? .on : mine.state == .invited ? .asked : .sent
        from = challenge.startsOn
        to = challenge.endsOn
        // Only a race over this week starts with what is on this week's bar and trail.
        let live = challenge.startsOn == week.monday
        let side = { (member: ChallengeMemberRecord) in
            Side(member.athleteID, name: member.displayName, me: member.me, week: week, live: live)
                .scored(member, ownPlan: week.ownPlan)
        }
        me = side(mine)
        friend = side(theirs)
    }
}

extension Race {
    /// How far apart the two are, 0 for level: a share of a full bar, or of the longer way walked.
    var gap: Double {
        switch kind {
        case .workouts: abs(me.share - friend.share)
        case .distance: abs(me.metres - friend.metres) / max(me.metres, friend.metres, 1)
        }
    }
}

extension Race.Side {
    /// Someone as this week's bar and trail have them.
    ///
    /// - Parameter live: false for a race that starts another week, with nothing in it yet.
    init(_ id: String, name: String, me: Bool, week: FriendsWeek, live: Bool = true) {
        let plates = live ? week.owners[id] : nil
        self.init(
            id: id, name: name, me: me, color: week.colors[id] ?? (me ? .blue : .red), done: plates?.done ?? 0,
            planned: max(1, week.plans[id] ?? 3), bests: plates?.bests ?? 0,
            metres: live ? week.walkers.first { $0.id == id }?.metres ?? 0 : 0)
    }
}

extension Race.Side {
    /// At the start with an empty bar until `ready`, so a page can open and then load it.
    func arriving(_ ready: Bool) -> Race.Side {
        guard !ready else { return self }
        var side = self
        (side.done, side.bests, side.metres) = (0, 0, 0)
        return side
    }

    /// With the server's score where it has one. The lifter's own newest
    /// workout or walk may not have reached the server yet, so theirs never goes
    /// down, and nor may a day added to their program: the race counts out of
    /// the number their program shows.
    fileprivate func scored(_ member: ChallengeMemberRecord, ownPlan: Int?) -> Race.Side {
        var side = self
        if let trained = member.trained { side.done = me ? max(done, trained) : trained }
        if let plan = member.planned { side.planned = max(1, plan, me ? ownPlan ?? 0 : 0) }
        if let ran = member.metres { side.metres = me ? max(metres, ran) : ran }
        side.done = min(side.done, side.planned)
        side.bests = min(bests, side.done)
        return side
    }
}
