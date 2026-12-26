import Foundation
import Store
import Training

/// The sky over one run, ride or class: how far, and a bar for every mile that was
/// timed, taller the faster it was.
nonisolated extension CardioSky {
    /// The most miles with a time over each; past it only the fastest has one.
    private static let toppedBars = 8
    /// The slowest mile's bar next to the fastest one's.
    private static let slowest = 0.45
    /// A last piece shorter than this much of a mile is where it was stopped, not a split.
    private static let shortest = 0.1

    /// - Parameter records: the ones it still holds.
    init(_ run: RunSummary, records: [CardioRecord], unit: RunUnit, now: Date) {
        let measure: CardioMeasure = run.metres > 0 ? .distance(run.scale) : .time
        let figure = measure.figure(measure.amount(run))
        let day = RunningWords(unit: unit).date(run.startedAt, now: now)
        let bars = Self.splitBars(run.splits.map(\.split), unit: unit)
        let fastest = bars.count > 1 ? bars.max { $0.share < $1.share } : nil
        let time = run.metres > 0 ? run.seconds.map(timeText) : nil
        let (ground, more) = Self.ground(run, fastest: fastest, records: records)
        self.init(
            title: RunningWords().title(run.exerciseID), number: figure.number, unit: figure.unit,
            note: [time, day].compactMap { $0 }.joined(separator: " · "), bars: bars, marked: fastest?.id,
            ground: ground, groundMore: more)
    }

    private init(
        title: String, number: String, unit: String, note: String, bars: [Bar], marked: Bar.ID?, ground: String,
        groundMore: String
    ) {
        self.title = title
        self.number = number
        self.unit = unit
        self.note = note
        self.bars = bars
        self.marked = marked
        self.ground = ground
        self.groundMore = groundMore
    }

    /// "Mile 5" and " was your fastest", "Your fastest ride" and " so far", or when it began.
    private static func ground(
        _ run: RunSummary, fastest: Bar?, records: [CardioRecord]
    ) -> (String, String) {
        if let fastest { return (fastest.name, String(localized: " was your fastest")) }
        if !run.isOnFoot, !records.isEmpty {
            return (
                String(localized: "Your fastest \(SessionNoun.of(run.exerciseID).one)"), String(localized: " so far")
            )
        }
        // Its start was made up, so it says nothing.
        guard !run.isTimeAssumed else { return ("", "") }
        return (run.startedAt.formatted(.dateTime.hour().minute()), "")
    }

    /// None with fewer than two whole miles: one alone is the run's own time.
    static func splitBars(_ splits: [RunSplit], unit: RunUnit) -> [Bar] {
        guard splits.count(where: { RunSplitBar.isWhole($0, unit: unit) }) > 1 else { return [] }
        let shown = splits.filter { $0.metres >= unit.metres * shortest && $0.seconds > 0 }
        let paces = shown.map { $0.seconds / $0.metres * unit.metres }
        let whole = zip(shown, paces).filter { RunSplitBar.isWhole($0.0, unit: unit) }.map(\.1)
        guard let best = whole.min(), let worst = whole.max() else { return [] }
        let fastest = paces.indices.first { paces[$0] == best && RunSplitBar.isWhole(shown[$0], unit: unit) }
        var covered = 0.0
        let step = Int((Double(shown.count) / Double(toppedBars)).rounded(.up))
        return shown.indices.map { index in
            covered += shown[index].metres
            // A short last piece can be quicker than any whole mile, and never stands over the fastest.
            let level = worst > best ? min(1, max(0, (worst - paces[index]) / (worst - best))) : 1
            let isWhole = RunSplitBar.isWhole(shown[index], unit: unit)
            let share = slowest + (1 - slowest) * level
            let text = timeText(paces[index])
            let place = isWhole ? "\(index + 1)" : DistanceUnit.long.value(ofMetres: covered).formatted()
            return Bar(
                id: "\(index)", share: index == fastest ? 1 : min(share, 0.99), number: text,
                unit: "/\(unit.rawValue)",
                name: isWhole
                    ? unit == .mi ? String(localized: "Mile \(index + 1)") : String(localized: "Km \(index + 1)")
                    : String(localized: "Last \(DistanceUnit.long.text(shown[index].metres))"),
                top: shown.count <= toppedBars || index == fastest ? text : nil,
                label: (index + 1) % step == 0 || !isWhole && step == 1 ? place : nil)
        }
    }
}
