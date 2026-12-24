import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// A challenge between the lifter and one friend: who climbs higher up their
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

    /// Where it stands: the lifter owes an answer, the friend does, or it is on.
    enum Stage { case asked, sent, on }

    /// One of the two, with what they have done in it.
    struct Side: Equatable, Identifiable {
        let id: String
        let name: String
        let me: Bool
        let color: PlateColor
        /// Workouts done and planned.
        var done = 0
        var planned = 3
        var metres: Double = 0
        /// Whole minutes of any cardio.
        var minutes = 0
        /// Working sets done and planned; nil until the server has counted both people's.
        var sets: Sets?
        /// A lift's gain since the start, week by week, in percent.
        var gains: [GainLine.Point] = []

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
    var friend: Side
    /// "2026-12-21" and "2026-12-27".
    let from: String
    let to: String

    var sides: [Side] { [me, friend] }
}

extension Race {
    /// Nil for the kinds of challenge that are not between two people.
    ///
    /// - Parameter today: "2026-12-24", which says how far through its weeks a lift is.
    init?(_ challenge: ChallengeRecord, week: FriendsWeek, today: String = LocalDate.string(for: .now)) {
        guard let kind = Kind(challenge.kind), let mine = challenge.members.first(where: \.me),
            let theirs = challenge.members.first(where: { !$0.me })
        else { return nil }
        id = challenge.id
        self.kind = kind
        exerciseID = challenge.exerciseID
        stage = challenge.state == .running ? .on : mine.state == .invited ? .asked : .sent
        from = challenge.startsOn
        to = challenge.endsOn
        // Only a challenge over this week starts with what is on this week's mountain and trail.
        let live = challenge.startsOn == week.monday
        let days = ChallengeText.days(from: challenge.startsOn, to: challenge.endsOn) + 1
        let through = Double(ChallengeText.days(from: challenge.startsOn, to: today) + 1) / Double(max(days, 1))
        let side = { (member: ChallengeMemberRecord) in
            var side = Side(member.athleteID, name: member.displayName, me: member.me, week: week, live: live)
                .scored(member, week: week, live: live)
            if kind == .minutes, let score = member.score {
                side.minutes = member.me ? max(side.minutes, Int(score)) : Int(score)
            }
            side.gains = Side.gains(member.gainWeeks, weeks: max(1, days / 7), through: through)
            return side
        }
        me = side(mine)
        friend = side(theirs)
        // Two people are only compared on the same count.
        if me.sets == nil || friend.sets == nil { (me.sets, friend.sets) = (nil, nil) }
    }

    /// How far apart the two are, 0 for level: a share of the climb, of the bigger gain, or of the most walked or done.
    var gap: Double {
        switch kind {
        case .workouts: abs(me.share - friend.share)
        case .lift: abs(me.gain - friend.gain) / max(me.gain, friend.gain, 1)
        case .distance, .minutes:
            abs(me.along(kind) - friend.along(kind)) / max(me.along(kind), friend.along(kind), 1)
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
            minutes: live && me ? week.ownCardio : 0)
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
    ///   - weeks: how many it runs for.
    ///   - through: how much of it has passed, 0 to 1.
    static func gains(_ gains: [Double]?, weeks: Int, through: Double) -> [GainLine.Point] {
        guard let gains, !gains.isEmpty else { return [.start] }
        let ended = gains.dropLast().enumerated().map { index, gain in
            GainLine.Point(along: Double(index + 1) / Double(weeks), gain: gain)
        }
        let now = GainLine.Point(along: min(1, max(through, ended.last?.along ?? 0)), gain: gains.last ?? 0)
        return [.start] + ended + [now]
    }

    /// With the server's score where it has one. The lifter's own newest
    /// workout or walk may not have reached the server yet, so theirs never goes
    /// down, and nor may a day added to their program: a challenge counts out of
    /// the number their program shows.
    fileprivate func scored(_ member: ChallengeMemberRecord, week: FriendsWeek, live: Bool) -> Race.Side {
        var side = self
        if let trained = member.trained { side.done = me ? max(done, trained) : trained }
        if let plan = member.planned { side.planned = max(1, plan, me ? week.ownPlan ?? 0 : 0) }
        if let ran = member.metres { side.metres = me ? max(metres, ran) : ran }
        if let sets = member.sets, let planned = member.plannedSets, planned > 0 {
            // Sets past the plan never count.
            side.sets = Sets(done: min(planned, me && live ? max(sets, week.ownSets) : sets), planned: planned)
        }
        side.done = min(side.done, side.planned)
        return side
    }
}
