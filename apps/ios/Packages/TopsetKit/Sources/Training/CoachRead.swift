// The coach's read of a finished week: the one thing holding the lifter back
// most. It rules causes out in the order a coach does. A lift that a limit
// points away from, a wanted muscle nothing trains, eating, effort, rest, sleep,
// cardio and tiredness all come before more sets, because extra sets fix none of them.
// Then comes a job no lift does, first of all for a muscle to bring up.
// Ported from packages/training/src/coachRead.ts; both run coach-read.json.

public struct CoachRead: Sendable {
    /// Weight falling this share of body weight over 4 weeks is too fast to build muscle on.
    static let fallingShare = 0.01
    /// Gaining this share of body weight a week builds muscle with little fat.
    static let gainShare = 0.0025
    /// Rated sets, or rests, needed before either is judged.
    static let minReads = 4
    /// A set at this RPE or under stopped with 4 or more reps left.
    static let easyRPE = 6.0
    /// Reps left, at the median, that still count as hard.
    static let hardLeft = 3.0
    /// Under two minutes costs a compound lift reps on its next set.
    static let shortRest = 120.0
    static let fullRest = 180.0
    /// The most sets a week one answer adds to a muscle under its range.
    static let mostAdded = 4.0
    /// A lift stuck this long at enough sets gets another lift in its place.
    static let newLiftWeeks = 5

    /// A muscle most of whose lifts are stuck, led by the one stuck longest.
    private struct StuckGroup {
        let group: MuscleGroup
        let lead: StuckLift
        let lifts: [CoachInput.Lift]
    }

    /// Every cause found, the first one the answer. The caller moves to the next when it has no fix to offer.
    public static func answers(_ input: CoachInput) -> [CoachAnswer] {
        let read = CoachRead(input)
        return read.drafts.filter { !input.declined.contains($0.key) }.map { draft in
            var answer = draft
            answer.cleared = read.cleared(for: draft)
            return answer
        }
    }

    let input: CoachInput
    private let stuck: [StuckGroup]

    init(_ input: CoachInput) {
        self.input = input
        stuck = Self.stuckGroups(input)
    }

    private var drafts: [CoachAnswer] {
        let limits = input.limits.map { limit in
            var answer = CoachAnswer(kind: .limit, key: "limit:\(limit.exerciseId)")
            answer.exerciseId = limit.exerciseId
            answer.slotKey = limit.slotKey
            answer.area = limit.area
            return answer
        }
        let missed = input.missed.map { muscle in
            var answer = CoachAnswer(kind: .missed, key: "missed:\(muscle.rawValue)")
            answer.muscle = muscle
            return answer
        }
        // Less food means less to build with: holding steady is the win, so extra work waits.
        let cutting = input.losingOnPurpose || underfed
        let first = limits + missed + (cutting ? [] : gaps(focused: true))
        let habits = shortSleep + (cutting ? [] : moreCardio)
        return first + eating + effort + rest + habits + tired + (cutting ? [] : work + gaps(focused: false))
    }

    /// Every muscle that is stuck, the ones to bring up first, then the furthest under its range.
    private static func stuckGroups(_ input: CoachInput) -> [StuckGroup] {
        let once = input.eachLift
        let found: [(group: StuckGroup, rank: Double)] = input.muscles.compactMap { muscle in
            let lifts = once.filter { $0.group == muscle.group }
            let reads = lifts.compactMap { StuckLift.read($0, weekEnd: input.weekEnd) }
            let stuck = reads.compactMap { $0 }
            let most = stuck.map(\.weeks).max()
            guard let lead = stuck.first(where: { $0.weeks == most }), stuck.count * 2 > reads.count,
                !input.waiting.contains(muscle.group), let band = PeriodVolume.groupTargets[muscle.group]
            else { return nil }
            let share = band.min > 0 ? Swift.min(1, muscle.sets / band.min) : 1
            let rank = (input.focus.contains(muscle.group) ? 0 : 2) + share
            return (StuckGroup(group: muscle.group, lead: lead, lifts: lifts), rank)
        }
        // Equal ranks keep the program's order.
        return found.enumerated().sorted {
            $0.element.rank == $1.element.rank ? $0.offset < $1.offset : $0.element.rank < $1.element.rank
        }.map(\.element.group)
    }

    /// Weight falling on a lifter who wants muscle and didn't mean to lose it.
    private var underfed: Bool {
        guard input.goal == .muscle, !input.losingOnPurpose, let weight = input.weight else { return false }
        return weight.changeLb <= -Self.fallingShare * weight.nowLb
    }

    private var eating: [CoachAnswer] {
        guard underfed, let first = stuck.first, let weight = input.weight else { return [] }
        let gain = Swift.max(0.5, roundHalfUp(weight.nowLb * Self.gainShare * 2) / 2)
        return [
            CoachAnswer(
                kind: .losingWeight, key: "losing_weight", about: first.lead, from: Self.tenth(weight.changeLb / 4),
                to: gain)
        ]
    }

    private var effort: [CoachAnswer] {
        stuck.compactMap { group in
            let rpes = group.lifts.flatMap(\.rpes)
            let early = rpes.count { $0 <= Self.easyRPE }
            guard rpes.count >= Self.minReads, early * 2 >= rpes.count, group.lifts.contains(where: \.easy) else {
                return nil
            }
            return CoachAnswer(
                kind: .stoppingEarly, key: "stopping_early:\(group.group.rawValue)", about: group.lead,
                from: roundHalfUp(10 - Pace.median(rpes)))
        }
    }

    private var rest: [CoachAnswer] {
        stuck.compactMap { group in
            guard let taken = Self.rest(of: group.lead.lift), taken < Self.shortRest else { return nil }
            return CoachAnswer(
                kind: .shortRest, key: "short_rest:\(group.lead.lift.exerciseId)", about: group.lead, from: taken,
                to: Self.fullRest)
        }
    }

    /// The median rest of a compound lift, to 5 seconds; nil for the rest, or with too few to say.
    private static func rest(of lift: CoachInput.Lift) -> Double? {
        guard lift.compound, lift.restsS.count >= minReads else { return nil }
        return roundHalfUp(Pace.median(lift.restsS) / 5) * 5
    }

    /// How much harder the same weights felt this week, on average; nil when they didn't.
    var feelsHarder: Double? {
        let shifts = input.ratingShifts
        let mean = shifts.reduce(0, +) / Double(Swift.max(1, shifts.count))
        let agree = shifts.count(where: { $0 > 0 }) >= CheckInHighlights.harderLifts
        return mean >= CheckInHighlights.harderRPE && agree ? mean : nil
    }

    private var tired: [CoachAnswer] {
        guard let by = feelsHarder, input.weeksLeft > 0 else { return [] }
        var answer = CoachAnswer(kind: .tired, key: "tired")
        answer.from = roundHalfUp(by)
        return [answer]
    }

    /// More sets for a stuck muscle with room for them; past that, or stuck for long, another lift.
    private var work: [CoachAnswer] {
        stuck.compactMap { group in
            guard let muscle = input.muscles.first(where: { $0.group == group.group }), muscle.answer != .remove,
                let band = PeriodVolume.groupTargets[group.group]
            else { return nil }
            let under = (band.min - muscle.sets).rounded(.up)
            let short = input.goal == .strength ? 0 : Swift.min(Self.mostAdded, under)
            let to = muscle.sets + Swift.max(BlockVolume.step, short)
            if to <= band.max, short > 0 || group.lead.weeks < Self.newLiftWeeks {
                return CoachAnswer(
                    kind: .moreSets, key: "more_sets:\(group.group.rawValue)", about: group.lead, from: muscle.sets,
                    to: to)
            }
            return CoachAnswer(kind: .newLift, key: "new_lift:\(group.lead.lift.exerciseId)", about: group.lead)
        }
    }

    /// What is fine beside this answer, or beside none.
    func cleared(for answer: CoachAnswer?) -> CoachAnswer.Cleared {
        // An answer about the lifter's days rather than one muscle, so every lift's sets count.
        let isWhole = answer.map { [.losingWeight, .shortSleep, .moreCardio].contains($0.kind) } ?? true
        let group = isWhole ? nil : answer?.group
        let rpes = input.lifts.filter { group == nil || $0.group == group }.flatMap(\.rpes)
        let left = roundHalfUp(10 - Pace.median(rpes))
        let taken = input.lifts.first { $0.exerciseId == answer?.exerciseId }.flatMap(Self.rest)
        // Losing it faster than this costs muscle, even on purpose.
        let steady = input.weight.flatMap { $0.changeLb / 4 > -Self.fallingShare * $0.nowLb ? $0.changeLb / 4 : nil }
        return CoachAnswer.Cleared(
            left: rpes.count >= Self.minReads && left <= Self.hardLeft ? left : nil,
            restS: taken.flatMap { $0 >= Self.shortRest ? $0 : nil },
            weightLbWeek: input.goal == .muscle && !underfed ? steady.map(Self.tenth) : nil,
            sleepMin: CoachSleep(input).flatMap { $0.shortWeeks == 0 ? $0.recent : nil },
            cardio: CoachCardio(input).flatMap { $0.isFine ? $0.recent : nil })
    }

    /// A tenth, half away from zero.
    private static func tenth(_ value: Double) -> Double {
        let size = roundHalfUp(abs(value) * 10) / 10
        return value < 0 && size > 0 ? -size : size
    }
}
