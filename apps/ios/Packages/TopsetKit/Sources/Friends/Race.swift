import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// A challenge between the lifter and a friend, or several: who climbs higher up their
/// own week of sets, who gains most on one lift, who walks and runs furthest,
/// or who does the most minutes of any cardio. To the server they are a
/// "week", a "duel", a "miles" and a "minutes" challenge, and it scores all four.
struct Race: Identifiable, Equatable {
    enum Kind: CaseIterable, Hashable {
        case workouts, lift, distance, minutes

        /// The ones on lifting, then the ones on cardio, as they are picked from.
        static let lifting: [Self] = [.workouts, .lift]
        static let cardio: [Self] = [.distance, .minutes]

        var challenge: ChallengeKind {
            switch self {
            case .workouts: .week
            case .lift: .duel
            case .distance: .miles
            case .minutes: .minutes
            }
        }

        init?(_ kind: ChallengeKind) {
            switch kind {
            case .week: self = .workouts
            case .duel: self = .lift
            case .miles: self = .distance
            case .minutes: self = .minutes
            case .league, .goal, .milesGoal, .milesRace, .both: return nil
            }
        }
    }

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
        /// A lift's gain since the start, week by week, in percent.
        var gains: [GainLine.Point] = []
        /// They have said yes.
        var isIn = true

        struct Sets: Equatable {
            var done: Int
            var planned: Int
        }

        /// How far along the trail they stand: as far as they went, or for all
        /// cardio 100 metres a minute, since a class covers no ground.
        func along(_ kind: Kind) -> Double { kind == .minutes ? Double(minutes) * 100 : metres }

        var firstName: String { FriendsText.firstName(name) }
        /// How far up their own week they are, 0 to 1.
        var share: Double {
            let (done, planned) = sets.map { ($0.done, $0.planned) } ?? (self.done, self.planned)
            return planned > 0 ? min(1, Double(done) / Double(planned)) : 0
        }
        /// The gain so far, in percent.
        var gain: Double { gains.last?.gain ?? 0 }
        /// Whether their line on a lift ever leaves the start.
        var hasGained: Bool { gains.contains { $0.gain > 0 } }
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
    /// Everyone else in it, when it was started with several friends.
    var more: [Side] = []
    /// Asked, and not answered yet, in one that is on already.
    var waiting: [Side] = []
    /// Started with more than one friend, so it goes on when the lifter leaves.
    var several = false

    var others: [Side] { [friend] + more }
    var sides: [Side] { [me] + others }
}

extension Race {
    /// Nil for the kinds of challenge that nobody races in.
    ///
    /// - Parameter today: "2026-12-24", which says how far through its weeks a lift is.
    init?(_ challenge: ChallengeRecord, week: FriendsWeek, today: String = LocalDate.string(for: .now)) {
        let several = challenge.several
        let isOn = challenge.state == .running
        // One with several friends starts with the first yes, so some may still owe an answer.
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
        // Only a challenge over this week starts with what is on this week's mountain and trail.
        let live = week.isWhole(from: challenge.startsOn, to: challenge.endsOn)
        let own = week.ownTotal(from: challenge.startsOn, to: challenge.endsOn)
        let days = ChallengeText.days(from: challenge.startsOn, to: challenge.endsOn) + 1
        let through = Double(ChallengeText.days(from: challenge.startsOn, to: today) + 1) / Double(max(days, 1))
        let colors = several ? Self.colors(challenge.members, known: week.colors) : [:]
        let side = { (member: ChallengeMemberRecord) in
            var side = Side(member.athleteID, name: member.displayName, me: member.me, week: week, live: live)
                .scored(member, own: own, ownPlan: live ? week.ownPlan : nil)
            if kind == .minutes, let score = member.score {
                side.minutes = max(side.minutes, Int(score))
            }
            side.gains = Side.gains(member.gainWeeks, days: days, through: through)
            side.isIn = member.state == .joined
            if let color = colors[member.athleteID] { side.color = color }
            return side
        }
        me = side(mine)
        friend = side(theirs)
        more = others.filter { $0.athleteID != theirs.athleteID }.map(side)
        waiting = isOn ? challenge.members.filter { !$0.me && $0.state == .invited }.map(side) : []
        matchCounts()
    }

    /// People are only compared on the same count: everyone's sets, or everyone's workouts.
    private mutating func matchCounts() {
        guard sides.contains(where: { $0.sets == nil }) else { return }
        (me.sets, friend.sets) = (nil, nil)
        for index in more.indices { more[index].sets = nil }
    }

    /// How far the lifter is from whoever is closest, 0 for level: a share of
    /// the climb, of the bigger gain, or of the most walked or done.
    var gap: Double { others.map { gap(to: $0) }.min() ?? 0 }

    private func gap(to other: Side) -> Double {
        switch kind {
        case .workouts: abs(me.share - other.share)
        case .lift: abs(me.gain - other.gain) / max(me.gain, other.gain, 1)
        case .distance, .minutes:
            abs(me.along(kind) - other.along(kind)) / max(me.along(kind), other.along(kind), 1)
        }
    }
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
        (side.done, side.metres, side.minutes, side.sets, side.gains) = (0, 0, 0, nil, [.start])
        return side
    }

    /// A lift's gain at the end of each week as points along the whole challenge, the last one today.
    ///
    /// - Parameters:
    ///   - gains: percent at the end of each week so far, the running one last.
    ///   - days: how many it runs for.
    ///   - through: how much of it has passed, 0 to 1.
    static func gains(_ gains: [Double]?, days: Int, through: Double) -> [GainLine.Point] {
        guard let gains, !gains.isEmpty else { return [.start] }
        let ended = gains.dropLast().enumerated().map { index, gain in
            GainLine.Point(along: min(1, Double((index + 1) * 7) / Double(max(days, 1))), gain: gain)
        }
        let now = GainLine.Point(along: min(1, max(through, ended.last?.along ?? 0)), gain: gains.last ?? 0)
        return [.start] + ended + [now]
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
