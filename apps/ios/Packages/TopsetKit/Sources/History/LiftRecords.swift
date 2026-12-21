import Foundation
import Store
import Training

/// A lift's three records: the best estimated 1RM, the heaviest set and the
/// most reps. A hold, carry or piece of cardio has its own best, its most in
/// a day or best pace, and how many sessions. A record set in the latest
/// session is new, and gets a gold dot.
struct LiftRecords: Hashable {
    struct Cell: Hashable, Identifiable {
        let title: String
        /// "127", "100 × 6", "1:05".
        let value: String
        /// The unit after a load, "lb"; nil when the value has none.
        let unit: String?
        /// "Dec 11", or "since Oct 3" for a count.
        let detail: String
        let isNew: Bool
        var id: String { title }
    }

    let cells: [Cell]

    /// Records worked out elsewhere, such as a runner's.
    init(cells: [Cell]) { self.cells = cells }

    init(_ history: ExerciseHistory, tracking: Tracking = .weightReps) {
        let newest = history.sessions.first?.date
        let day = Self.day
        func isNew(_ date: Date) -> Bool { date == newest }
        if let best = history.best {
            cells = Self.measured(history, best: best, tracking: tracking)
            return
        }
        var cells: [Cell] = []
        let estimates = history.sessions.compactMap { session in session.e1rmLb.map { (session.date, $0) } }
        // Ties go to the earliest: the record was set the first time.
        if let top = estimates.reversed().max(by: { $0.1 < $1.1 }) {
            cells.append(
                Cell(
                    title: String(localized: "Best est. max"), value: loadText(top.1, whole: true),
                    unit: WeightUnit.current.symbol, detail: day(top.0), isNew: isNew(top.0)))
        }
        let sets = history.sessions.reversed().flatMap { session in
            session.sets.filter { $0.type.isWork && ($0.reps ?? 0) > 0 }.map { (session.date, $0) }
        }
        let loaded = sets.filter { ($0.1.loadLb ?? 0) > 0 }
        if let heaviest = loaded.max(by: { Self.heavier($1.1, than: $0.1) }) {
            cells.append(
                Cell(
                    title: String(localized: "Heaviest set"), value: Self.text(heaviest.1), unit: nil,
                    detail: day(heaviest.0), isNew: isNew(heaviest.0)))
        }
        if let most = (loaded.isEmpty ? sets : loaded).max(by: { Self.moreReps($1.1, than: $0.1) }) {
            cells.append(
                Cell(
                    title: String(localized: "Most reps"), value: Self.text(most.1), unit: nil,
                    detail: day(most.0), isNew: isNew(most.0)))
        }
        self.cells = cells
    }

    /// "100 × 6", or "12" for a bodyweight set.
    static func text(_ set: SetInput) -> String {
        let reps = set.reps.map(String.init) ?? "–"
        guard let load = set.loadLb, load > 0 else { return reps }
        return "\(loadText(load)) × \(reps)"
    }

    /// Heavier wins; at one weight, more reps. Equal sets keep the first.
    static func heavier(_ set: SetInput, than other: SetInput) -> Bool {
        let load = set.loadLb ?? 0
        let otherLoad = other.loadLb ?? 0
        return load != otherLoad ? load > otherLoad : (set.reps ?? 0) > (other.reps ?? 0)
    }

    /// More reps wins; at one count, heavier.
    static func moreReps(_ set: SetInput, than other: SetInput) -> Bool {
        let reps = set.reps ?? 0
        let otherReps = other.reps ?? 0
        return reps != otherReps ? reps > otherReps : (set.loadLb ?? 0) > (other.loadLb ?? 0)
    }

    /// "Dec 11".
    static func day(_ date: Date) -> String { date.formatted(.dateTime.day().month(.abbreviated)) }

    private static func measured(_ history: ExerciseHistory, best: MeasureBest, tracking: Tracking) -> [Cell] {
        let newest = history.sessions.first?.date
        func isNew(_ date: Date) -> Bool { date == newest }
        var cells: [Cell] = []
        let values = history.sessions.reversed().compactMap { session in session.measure.map { (session.date, $0) } }
        if let top = values.max(by: { $0.1 < $1.1 }) {
            cells.append(
                Cell(
                    title: best.title, value: best.text(top.1, scale: history.scale), unit: nil, detail: day(top.0),
                    isNew: isNew(top.0)))
        }
        if let pace = history.bestPace {
            cells.append(Cell(title: String(localized: "Best pace"), value: pace, unit: nil, detail: "", isNew: false))
        } else if best == .longestHold {
            let totals = history.sessions.reversed().map { session in
                (
                    session.date,
                    session.sets.filter { $0.type.isWork }.compactMap { $0.seconds(for: tracking) }.reduce(0, +)
                )
            }
            if let most = totals.max(by: { $0.1 < $1.1 }), most.1 > 0 {
                cells.append(
                    Cell(
                        title: String(localized: "Most in a day"), value: timeText(most.1), unit: nil,
                        detail: day(most.0), isNew: isNew(most.0)))
            }
        }
        if let first = history.sessions.last {
            cells.append(
                Cell(
                    title: String(localized: "Workouts"), value: "\(history.workouts.count)", unit: nil,
                    detail: "since \(day(first.date))", isNew: false))
        }
        return cells
    }
}
