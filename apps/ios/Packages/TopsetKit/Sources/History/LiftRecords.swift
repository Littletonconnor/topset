import Foundation
import Store
import Training

/// The records of a hold, a carry or a piece of cardio: its own best, its most
/// in a day or best pace, and how many sessions. A record set in the latest
/// session is new, and gets a gold dot. A lift in reps has none here: its page
/// says them its own way.
struct LiftRecords: Hashable {
    struct Cell: Hashable, Identifiable {
        let title: String
        /// "1:05", "3.1 mi".
        let value: String
        /// The unit after the value; nil when it has its own.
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
        cells = history.best.map { Self.measured(history, best: $0, tracking: tracking) } ?? []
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
                    title: String(localized: "Workouts"), value: "\(history.sessions.count)", unit: nil,
                    detail: "since \(day(first.date))", isNew: false))
        }
        return cells
    }
}
