// The limits a model must repeat when it quotes a summary, in the house voice.
// Ported from packages/training/src/summaryCaveats.ts.

public enum SummaryCaveats {
    public static let targets = "Targets are typical hypertrophy ranges, not the lifter's own."
    public static let readiness = "Readiness needs 14 days of HRV, resting HR or sleep."

    static func make(
        input: TrainingSummary.Input,
        history: LiftHistory,
        volume: PeriodVolume,
        recovery: Recovery?
    ) -> [String] {
        var caveats: [String] = []
        if let unrated = unrated(history, input.period) { caveats.append(unrated) }
        if input.volumeBy == .group, !volume.rows.isEmpty { caveats.append(targets) }
        let unknown = volume.unknownExercises.count
        if unknown > 0 {
            let noun = plural(unknown, "logged exercise isn't", "logged exercises aren't")
            caveats.append("\(noun) in the catalog, so not counted.")
        }
        if input.metrics != nil, recovery == nil { caveats.append(readiness) }
        return caveats
    }

    private static func plural(_ count: Int, _ one: String, _ many: String) -> String {
        "\(count) \(count == 1 ? one : many)"
    }

    private static func unrated(_ history: LiftHistory, _ period: Span) -> String? {
        var sets = 0
        var unrated = 0
        for exposures in history.lifts {
            for exposure in exposures.within(period.from, period.to) {
                sets += exposure.sets.count
                unrated += exposure.unratedSets
            }
        }
        guard unrated > 0 else { return nil }
        return "\(unrated) of \(plural(sets, "set has", "sets have")) no RPE; their est. maxes assume a set to failure."
    }
}
