import Contracts
import DesignSystem
import Foundation
import Store

/// A challenge between the lifter and a friend, or several: a tug of war each side pulls with
/// how much of its own plan is done, who gains most on one lift, who walks and runs furthest,
/// who does the most minutes of any cardio, one thing to do best or first, or one of the games. The server scores them all.
struct Race: Identifiable, Equatable {
    /// Where it stands: the lifter owes an answer, every friend does, or it is on.
    enum Stage { case asked, sent, on }

    /// One person in it, with what they have done.
    struct Side: Equatable, Identifiable {
        let id: String
        let name: String
        let me: Bool
        var color: PlateColor
        /// Workouts done and planned.
        var done = 0
        var planned = 3
        var metres: Double = 0
        /// Whole minutes of any cardio.
        var minutes = 0
        /// Working sets done and planned; nil until the server has counted everyone's.
        var sets: Sets?
        /// A lift's gain since the start, in percent.
        var gain: Double = 0
        /// Which side of the rope they are on, when several friends pull; nil until it starts.
        var team: Int?
        /// Metres they began ahead on the trail.
        var headStart: Double = 0
        /// What they have done in a game.
        var play = RacePlay()
        /// Push-ups, reps or seconds in a challenge on one thing; nil before their first go.
        var best: Int?
        /// They got there first.
        var isFirst = false
        /// They have said yes.
        var isIn = true

        struct Sets: Equatable {
            var done: Int
            var planned: Int
        }

        /// Where they stand on the trail: how far they went, past any head start.
        var along: Double { metres + headStart }

        var firstName: String { FriendsText.firstName(name) }
        /// How much of their own plan is done, 0 to 1.
        var share: Double {
            let (done, planned) = sets.map { ($0.done, $0.planned) } ?? (self.done, self.planned)
            return planned > 0 ? min(1, Double(done) / Double(planned)) : 0
        }
    }

    let id: String
    let kind: Kind
    /// The lift it is on, for one lift.
    var exerciseID: String?
    let stage: Stage
    var me: Side
    /// The one it is with, or whoever started it when it is with several.
    var friend: Side
    /// "2026-12-21" and "2026-12-27".
    let from: String
    let to: String
    /// The day it begins with whoever is in, if someone hasn't answered by then; nil once it is on.
    var answerBy: String?
    /// Everyone else in it, when it was started with several friends.
    var more: [Side] = []
    /// Asked, and not answered yet, in one that is on already.
    var waiting: [Side] = []
    /// Started with more than one friend, so it goes on when the lifter leaves.
    var several = false
    /// Where a game stands beside its people.
    var game = RaceGame()
    /// "Coffee": what it is played for.
    var playingFor: String?

    var others: [Side] { [friend] + more }
    var sides: [Side] { [me] + others }

    /// Its last day is over, so nothing the lifter does now counts; its result takes its place once it syncs.
    func isOver(on today: String) -> Bool { stage == .on && to < today }
}

extension Race {
    /// Nil for the kinds of challenge that nobody races in.
    init?(_ challenge: ChallengeRecord, week: FriendsWeek) {
        let several = challenge.several
        let isOn = challenge.state == .running
        // One from before challenges waited for everyone can be on with someone still to answer.
        let others = challenge.members.filter { !$0.me && (!several || !isOn || $0.state == .joined) }
        guard let kind = Kind(challenge.kind), let mine = challenge.members.first(where: \.me),
            let theirs = others.first(where: { $0.athleteID == challenge.invitedBy }) ?? others.first
        else { return nil }
        id = challenge.id
        self.kind = kind
        exerciseID = challenge.exerciseID
        self.several = several
        stage = isOn ? .on : mine.state == .invited ? .asked : .sent
        from = challenge.startsOn
        to = challenge.endsOn
        answerBy = challenge.answerBy
        // Only a challenge over this week starts with what is on this week's bar and trail.
        let live = week.isWhole(from: challenge.startsOn, to: challenge.endsOn)
        let own = week.ownTotal(from: challenge.startsOn, to: challenge.endsOn)
        let colors = several ? Self.colors(challenge.members, known: week.colors) : [:]
        let side = { (member: ChallengeMemberRecord) in
            var side = Side(member.athleteID, name: member.displayName, me: member.me, week: week, live: live)
                .scored(member, own: own, ownPlan: live ? week.ownPlan : nil)
            if kind == .minutes, let score = member.score {
                side.minutes = max(side.minutes, Int(score))
            }
            side.gain = member.gainWeeks?.last ?? member.gainPct ?? 0
            (side.team, side.headStart) = (member.side, member.headStartM ?? 0)
            side.isIn = member.state == .joined
            if kind.isGame { side = side.playing(member) }
            if kind.isFeat {
                side.best = member.score.flatMap { $0 > 0 ? Int($0) : nil }
                side.isFirst = challenge.first?.id == member.athleteID
            }
            if let color = colors[member.athleteID] { side.color = color }
            // Nobody has done anything in it until it is on.
            return side.arriving(isOn)
        }
        me = side(mine)
        friend = side(theirs)
        more = others.filter { $0.athleteID != theirs.athleteID }.map(side)
        waiting = isOn ? challenge.members.filter { !$0.me && $0.state == .invited }.map(side) : []
        game = RaceGame(challenge)
        playingFor = challenge.playingFor
        matchCounts()
    }

    /// People are only compared on the same count: everyone's sets, or everyone's workouts.
    private mutating func matchCounts() {
        guard sides.contains(where: { $0.sets == nil }) else { return }
        (me.sets, friend.sets) = (nil, nil)
        for index in more.indices { more[index].sets = nil }
    }

    /// How far the lifter is from whoever is closest, 0 for level: a share of
    /// a plan, of the bigger gain, or of the most walked or done. A game that
    /// waits for the lifter comes before them all, and any other after.
    var gap: Double {
        if kind.isGame { return isMyTurn ? -1 : 2 }
        if kind == .workouts { return abs(rope.mine.share - rope.theirs.share) }
        return others.map { gap(me.score(kind), $0.score(kind)) }.min() ?? 0
    }

    private func gap(_ mine: Double, _ theirs: Double) -> Double { abs(mine - theirs) / max(mine, theirs, 1) }
}

extension Race.Side {
    /// Someone as this week has them.
    ///
    /// - Parameter live: false for a challenge that starts another week, with nothing in it yet.
    init(_ id: String, name: String, me: Bool, week: FriendsWeek, live: Bool = true) {
        let plates = live ? week.owners[id] : nil
        self.init(
            id: id, name: name, me: me, color: week.colors[id] ?? (me ? .blue : .red), done: plates?.done ?? 0,
            planned: max(1, week.plans[id] ?? 3),
            metres: live ? week.walkers.first { $0.id == id }?.metres ?? 0 : 0,
            minutes: live && me ? week.own.cardioMinutes : 0)
    }

    /// At the start until `ready`, so a page can open and then move them to where they are.
    func arriving(_ ready: Bool) -> Race.Side {
        guard !ready else { return self }
        var side = self
        (side.done, side.metres, side.minutes, side.sets, side.gain) = (0, 0, 0, nil, 0)
        (side.play.squares, side.play.line, side.best, side.isFirst) = ([], [], nil, false)
        return side
    }

    /// With the server's score where it has one. The lifter's own newest
    /// workout or walk may not have reached the server yet, so theirs never goes
    /// down, and nor may a day added to their program: a challenge counts out of
    /// the number their program shows.
    ///
    /// - Parameters:
    ///   - own: what the phone has the lifter doing on the challenge's days.
    ///   - ownPlan: the week's plan their program shows, for a challenge over just this week.
    fileprivate func scored(_ member: ChallengeMemberRecord, own: OwnWeek.Total?, ownPlan: Int?) -> Race.Side {
        var side = self
        let own = me ? own ?? OwnWeek.Total() : OwnWeek.Total()
        side.done = max(done, own.days)
        side.metres = max(metres, own.metres)
        side.minutes = max(minutes, own.minutes)
        if let trained = member.trained { side.done = me ? max(side.done, trained) : trained }
        if let plan = member.planned { side.planned = max(1, plan, me ? ownPlan ?? 0 : 0) }
        if let ran = member.metres { side.metres = me ? max(side.metres, ran) : ran }
        if let sets = member.sets, let planned = member.plannedSets, planned > 0 {
            // Sets past the plan never count.
            side.sets = Sets(done: min(planned, max(sets, own.sets)), planned: planned)
        }
        side.done = min(side.done, side.planned)
        return side
    }
}
