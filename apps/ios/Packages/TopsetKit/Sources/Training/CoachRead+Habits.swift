// What the coach's read makes of the hours outside the gym: two weeks of short
// sleep, and two weeks of much more cardio. Neither is an answer on its own.
// Each needs the lifting to show it too, and the numbers say the two happened
// together, never that one caused the other. No study sets the cut-offs: they
// are Topset's own. Ported from packages/training/src/coachHabits.ts.

/// Days before a week's end: the last two weeks count as now, and the four before them are the usual.
private struct DaySpan {
    static let recent = DaySpan(back: 14, until: 0)
    static let usual = DaySpan(back: 42, until: 14)

    let back: Int
    let until: Int

    func contains(_ localDate: String, before weekEnd: String) -> Bool {
        localDate > LocalDay.adding(-back, to: weekEnd) && localDate <= LocalDay.adding(-until, to: weekEnd)
    }
}

/// Two weeks of sleep against the usual.
public struct CoachSleep: Hashable, Sendable {
    /// Nights needed of the last 14, and of the 28 before.
    static let recentNights = 10
    static let usualNights = 14
    /// Less than this is a watch taken off, not a night.
    static let leastNight = 180.0
    /// An hour under the usual, or less than six hours, is short.
    public static let underUsual = 60.0
    static let shortNight = 360.0
    /// What to aim for without a usual that is enough.
    static let enough = 420.0

    /// Minutes a night over the last two weeks.
    public let recent: Double
    /// The same over the four weeks before; nil with too few nights to say.
    public let usual: Double?
    /// How many of the two weeks were short.
    let shortWeeks: Int

    /// Nil with too few nights to say.
    public init?(_ input: CoachInput) {
        let nights = input.nights.filter { $0.minutes >= Self.leastNight }
        let within = { (span: DaySpan) in nights.filter { span.contains($0.localDate, before: input.weekEnd) } }
        let last = within(.recent)
        guard last.count >= Self.recentNights else { return nil }
        let before = within(.usual)
        let usual = before.count >= Self.usualNights ? Self.mean(before) : nil
        recent = Self.mean(last)
        self.usual = usual
        shortWeeks = [DaySpan(back: 7, until: 0), DaySpan(back: 14, until: 7)].count { week in
            let slept = Self.mean(within(week))
            return slept < Self.shortNight || (usual.map { slept <= $0 - Self.underUsual } ?? false)
        }
    }

    /// What to aim for.
    var aim: Double { usual.flatMap { $0 >= Self.shortNight ? $0 : nil } ?? Self.enough }

    private static func mean(_ nights: [CoachInput.Night]) -> Double {
        roundHalfUp(nights.map(\.minutes).reduce(0, +) / Double(max(1, nights.count)))
    }
}

/// Two weeks of cardio against the four before, each as an amount a week.
public struct CoachCardio: Hashable, Sendable {
    /// Up by this share is much more.
    static let muchMore = 4.0 / 3
    /// Fewer pieces than this in two weeks is too little to tire anyone.
    static let recentPieces = 4
    /// Weeks of the four before with any, for there to be a usual.
    static let usualWeeks = 3

    public let recent: Double
    public let before: Double
    /// Much more than the usual, and enough of it to matter.
    let isMuchMore: Bool

    /// Nil with none lately.
    public init?(_ input: CoachInput) {
        let within = { (span: DaySpan) in input.cardio.filter { span.contains($0.localDate, before: input.weekEnd) } }
        let total = { (pieces: [CoachInput.Cardio]) in pieces.map(\.amount).reduce(0, +) }
        let now = within(.recent)
        recent = total(now) / 2
        before = total(within(.usual)) / 4
        guard recent > 0 else { return nil }
        let weeks = [14, 21, 28, 35].count { !within(DaySpan(back: $0 + 7, until: $0)).isEmpty }
        isMuchMore =
            weeks >= Self.usualWeeks && now.count >= Self.recentPieces && recent >= before * Self.muchMore
    }

    var isFine: Bool { recent < before * Self.muchMore }
}

extension CoachRead {
    private static let legs: Set<MuscleGroup> = [.quads, .hamstrings, .glutes]

    /// Two short weeks while a big lift is stuck, the same weights feel harder, or the lifter is losing fat on purpose.
    var shortSleep: [CoachAnswer] {
        guard let sleep = CoachSleep(input), sleep.shortWeeks == 2 else { return [] }
        let big = longest(where: \.compound)
        guard big != nil || feelsHarder != nil || input.losingOnPurpose else { return [] }
        var answer =
            big.map { CoachAnswer(kind: .shortSleep, key: "short_sleep", about: $0) }
            ?? CoachAnswer(kind: .shortSleep, key: "short_sleep")
        answer.from = sleep.recent
        answer.to = sleep.aim
        return [answer]
    }

    /// Much more cardio while a leg lift is stuck.
    var moreCardio: [CoachAnswer] {
        guard let cardio = CoachCardio(input), cardio.isMuchMore,
            let lead = longest(where: { $0.group.map(Self.legs.contains) ?? false })
        else { return [] }
        return [
            CoachAnswer(
                kind: .moreCardio, key: "more_cardio", about: lead, from: cardio.before, to: cardio.recent)
        ]
    }

    /// The one of these stuck longest on its own, whatever the rest of its muscle does; the first of equals.
    private func longest(where matches: (CoachInput.Lift) -> Bool) -> StuckLift? {
        let free = input.eachLift.filter { matches($0) && !($0.group.map(input.waiting.contains) ?? false) }
        let lifts = free.compactMap { StuckLift.read($0, weekEnd: input.weekEnd).flatMap { $0 } }
        let most = lifts.map(\.weeks).max()
        return lifts.first { $0.weeks == most }
    }
}
