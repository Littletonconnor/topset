import Foundation
import Store
import Training

/// One best of its kind, such as the fastest mile, which the page of the run that set it names.
nonisolated struct CardioRecord: Hashable, Sendable {
    let title: String
    let value: String
    /// What it is a record of, before any rounding, so two that read the same aren't taken for one.
    let amount: Double
    let localDate: String
    /// How far, where every other record is how fast.
    var isLongest = false

    /// Those that set a new best when they were done, whether or not it was beaten since: never the first
    /// of its kind, nor a tie.
    /// - Parameter all: every piece of cardio, newest first.
    static func newBests(_ all: [RunSummary], unit: RunUnit) -> Set<RunSummary.ID> {
        var standing: [String: Double] = [:]
        var started: Set<String> = []
        var bests: Set<RunSummary.ID> = []
        for run in all.reversed() {
            let kind = run.isOnFoot ? (run.isWalk ? "walk" : "run") : run.exerciseID
            let rate = CardioRate.of(run.exerciseID)
            let own =
                run.isOnFoot
                ? onFoot([run], unit: unit, walks: run.isWalk)
                : rate.value(run, unit: unit).map { [ofRate(run, $0, unit)] } ?? []
            for record in own {
                let key = "\(kind) \(record.title)"
                let isLess = record.isLongest ? false : rate.lessIsBetter
                if let old = standing[key], isLess ? record.amount >= old : record.amount <= old { continue }
                standing[key] = record.amount
                if started.contains(kind) { bests.insert(run.id) }
            }
            if run.isOnFoot || !own.isEmpty { started.insert(kind) }
        }
        return bests
    }

    /// The records `run` still holds: none once another beat it, none for the only one of its
    /// kind, and a tie stays with the earlier. On foot it is measured against every run, or every walk;
    /// anything else against the same machine, class or swim.
    /// - Parameter all: every piece of cardio, newest first.
    static func held(by run: RunSummary, among all: [RunSummary], unit: RunUnit) -> [CardioRecord] {
        guard run.isOnFoot else { return fastest(run, among: all.filter { $0.exerciseID == run.exerciseID }, unit) }
        let kind = all.filter { $0.isOnFoot && $0.isWalk == run.isWalk }
        guard kind.count > 1 else { return [] }
        let own = onFoot([run], unit: unit, walks: run.isWalk)
        return onFoot(kind, unit: unit, walks: run.isWalk).filter(own.contains)
    }

    private static func fastest(_ run: RunSummary, among kind: [RunSummary], _ unit: RunUnit) -> [CardioRecord] {
        let rate = CardioRate.of(run.exerciseID)
        let timed = kind.reversed().compactMap { piece in rate.value(piece, unit: unit).map { (piece, $0) } }
        guard timed.count > 1, var best = timed.first else { return [] }
        for piece in timed.dropFirst() where rate.lessIsBetter ? piece.1 < best.1 : piece.1 > best.1 { best = piece }
        guard best.0.id == run.id else { return [] }
        return [ofRate(run, best.1, unit)]
    }

    private static func ofRate(_ run: RunSummary, _ amount: Double, _ unit: RunUnit) -> CardioRecord {
        CardioRecord(
            title: SessionNoun.of(run.exerciseID).fastest,
            value: CardioRate.of(run.exerciseID).textAlone(amount, unit: unit), amount: amount,
            localDate: run.localDate)
    }

    /// Fastest mile, 5K and longest; walks skip the 5K, which isn't a walking record.
    private static func onFoot(_ runs: [RunSummary], unit: RunUnit, walks: Bool) -> [CardioRecord] {
        let records = RunRecords.of(runs.map(\.input), unit: unit)
        var held: [CardioRecord] = []
        if let split = records.fastestSplit {
            held.append(
                CardioRecord(
                    title: unit == .mi ? String(localized: "Fastest mile") : String(localized: "Fastest km"),
                    value: timeText(split.value), amount: split.value, localDate: split.localDate))
        }
        if !walks, let fiveK = records.efforts.first(where: { $0.key == .fiveK }) {
            held.append(
                CardioRecord(
                    title: fiveK.key.title, value: timeText(fiveK.value), amount: fiveK.value,
                    localDate: fiveK.localDate))
        }
        if let longest = records.longest {
            held.append(
                CardioRecord(
                    title: walks ? String(localized: "Longest walk") : String(localized: "Longest run"),
                    value: DistanceUnit.long.text(longest.value), amount: longest.value, localDate: longest.localDate,
                    isLongest: true))
        }
        return held
    }
}
