import Foundation
import Store
import Training

/// The sky over one run, ride or class: how far, and a flag for every mile that was
/// timed, taller the faster it was.
nonisolated extension CardioSky {
    /// The most miles with a time on each; past it only the fastest has one.
    private static let toppedFlags = 8
    /// The slowest mile's flag next to the fastest one's.
    private static let slowest = 0.42
    /// A last piece shorter than this much of a mile is where it was stopped, not a split.
    private static let shortest = 0.1

    init(_ run: RunSummary, unit: RunUnit, now: Date) {
        let measure: CardioMeasure = run.metres > 0 ? .distance(run.scale) : .time
        let figure = measure.figure(measure.amount(run))
        let isThisYear = Calendar.current.isDate(run.startedAt, equalTo: now, toGranularity: .year)
        let style = Date.FormatStyle.dateTime.weekday(.wide).month(.abbreviated).day()
        let day = run.startedAt.formatted(isThisYear ? style : style.year())
        let miles = Self.miles(run.splits.map(\.split), unit: unit)
        let time = run.metres > 0 ? run.seconds.map(timeText) : nil
        self.init(
            title: RunningWords().title(run.exerciseID), number: figure.number, unit: figure.unit,
            note: [time, day].compactMap { $0 }.joined(separator: " · "), miles: miles,
            fastest: miles.max { $0.share < $1.share }?.id,
            caption: unit == .mi
                ? String(localized: "A flag for each mile. Taller is faster.")
                : String(localized: "A flag for each km. Taller is faster."))
    }

    /// None with fewer than two whole miles: one alone is the run's own time.
    static func miles(_ splits: [RunSplit], unit: RunUnit) -> [Mile] {
        guard splits.count(where: { RunSplitBar.isWhole($0, unit: unit) }) > 1 else { return [] }
        let shown = splits.filter { $0.metres >= unit.metres * shortest && $0.seconds > 0 }
        let paces = shown.map { $0.seconds / $0.metres * unit.metres }
        let whole = zip(shown, paces).filter { RunSplitBar.isWhole($0.0, unit: unit) }.map(\.1)
        guard let best = whole.min(), let worst = whole.max() else { return [] }
        let fastest = paces.indices.first { paces[$0] == best && RunSplitBar.isWhole(shown[$0], unit: unit) }
        var covered = 0.0
        let step = Int((Double(shown.count) / Double(toppedFlags)).rounded(.up))
        return shown.indices.map { index in
            covered += shown[index].metres
            // A short last piece can be quicker than any whole mile, and never stands over the fastest.
            let level = worst > best ? min(1, max(0, (worst - paces[index]) / (worst - best))) : 1
            let isWhole = RunSplitBar.isWhole(shown[index], unit: unit)
            let share = slowest + (1 - slowest) * level
            let text = timeText(paces[index])
            let place = isWhole ? "\(index + 1)" : DistanceUnit.long.value(ofMetres: covered).formatted()
            return Mile(
                id: "\(index)", share: index == fastest ? 1 : min(share, 0.99), number: text,
                unit: "/\(unit.rawValue)",
                name: isWhole
                    ? unit == .mi ? String(localized: "Mile \(index + 1)") : String(localized: "Km \(index + 1)")
                    : String(localized: "Last \(DistanceUnit.long.text(shown[index].metres))"),
                top: shown.count <= toppedFlags || index == fastest ? text : nil,
                label: (index + 1) % step == 0 || !isWhole && step == 1 ? place : nil)
        }
    }
}
