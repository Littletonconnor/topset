// A block review's "sets by week": each program week's sessions and sets,
// done against planned. Ported from packages/training/src/block.ts.

public struct BlockWeek: Codable, Hashable, Sendable {
    public var week: Int
    /// The week's first day: the program's start day plus whole weeks.
    public var from: String
    public var sessionsDone: Int
    public var sessionsPlanned: Int
    public var setsDone: Int
    public var setsPlanned: Int
    public var deload: Bool
    public var missed: [String]

    /// One row per block week that has started by `asOf`, week 1 first.
    public static func rows(
        block: BlockInput,
        planned: [PlannedSessionInput],
        sessions: [SessionInput],
        asOf: String
    ) -> [BlockWeek] {
        let start = block.start
        let last = asOf < block.end ? asOf : block.end
        var rows: [BlockWeek] = []
        for week in 1...max(1, block.weeks) where week <= block.weeks {
            let from = LocalDay.adding(7 * (week - 1), to: start)
            if from > last { break }
            let weekAdherence = Adherence(
                planned: planned, sessions: sessions, from: from, to: LocalDay.adding(6, to: from), asOf: asOf,
                weekFrom: start)
            rows.append(
                BlockWeek(
                    week: week, from: from, sessionsDone: weekAdherence.sessionsDone,
                    sessionsPlanned: weekAdherence.sessionsPlanned,
                    setsDone: weekAdherence.setsDone, setsPlanned: weekAdherence.setsPlanned,
                    deload: block.deloadWeeks.contains(week),
                    missed: weekAdherence.missed))
        }
        return rows
    }
}
