import Contracts
import Foundation
import Store
import Training

/// One day of a program as one week runs it: each planned exercise with that
/// week's deload and "This week only" changes applied, what changed on each,
/// and whether the whole day became a rest day or moved. The Day screen and
/// the program's week list read it, so both say the same thing.
struct DayWeek: Equatable {
    /// One planned exercise, as this week has it.
    struct Row: Equatable, Identifiable {
        /// The exercise as the plan has it, deload applied.
        let planned: Prescription
        /// What the session will start from this week.
        var shown: Prescription
        var skipped = false
        /// "Instead of Back Squat · 1 set fewer", or nil when unchanged.
        var change: String?

        var id: String { planned.slotKey }
        var isChanged: Bool { skipped || change != nil }
    }

    /// A change to the whole day.
    enum Whole: Equatable {
        case rest
        /// To this day, at midnight here.
        case moved(Date)
    }

    let rows: [Row]
    let whole: Whole?

    /// - Parameters:
    ///   - changes: that week's overrides for the day, oldest first.
    ///   - startingLoad: the load an exercise swapped in would start at, from
    ///     the lifter's history; nil leaves its weight to the day.
    init(
        day: ProgramDay,
        deload: PlanDeload?,
        changes: [AdjustOp],
        startingLoad: (String) -> Double? = { _ in nil }
    ) {
        var rows = day.prescriptions.map { prescription in
            let planned = PlanWeek.prescription(prescription, deload: deload)
            return Row(planned: planned, shown: planned)
        }
        var whole: Whole?
        for change in changes {
            switch change {
            case .skipDay:
                whole = .rest
            case .moveDay(let to):
                whole = ProgramBook.date(from: to).map(Whole.moved)
            default:
                for index in rows.indices where change.slotKey.map({ $0 == rows[index].id }) ?? true {
                    Self.apply(change, to: &rows[index], startingLoad: startingLoad)
                }
            }
        }
        self.rows = rows
        self.whole = whole
    }

    /// True when nothing about this week's day differs from the plan.
    var isAsPlanned: Bool { whole == nil && !rows.contains(where: \.isChanged) }

    /// The exercises the session will run, skipped ones left out.
    var running: [Row] { whole == .rest ? [] : rows.filter { !$0.skipped } }

    private static func apply(_ change: AdjustOp, to row: inout Row, startingLoad: (String) -> Double?) {
        var notes: [String] = []
        switch change {
        case .skipExercise:
            row.skipped = true
        case .swapExercise(_, let exerciseID):
            row.shown.exerciseID = exerciseID
            // The planned weight belongs to the planned lift: the new one starts
            // from its own history, else from the target effort.
            if case .load = row.shown.target {
                row.shown.target = startingLoad(exerciseID).map { .load(lb: $0) } ?? .rpe
            }
            notes.append("Instead of \(Catalog.name(row.planned.exerciseID))")
        case .changeSets(_, let delta):
            row.shown.sets = max(1, row.shown.sets + delta)
            let count = abs(delta)
            notes.append("\(count) \(count == 1 ? "set" : "sets") \(delta > 0 ? "more" : "fewer")")
        case .scaleLoad(_, let pct):
            if case .load(let lb) = row.shown.target {
                let type = Catalog.exercise(row.shown.exerciseID)?.loadingType ?? .machine
                row.shown.target = .load(lb: Loads.snap(lb * Double(100 + pct) / 100, loadingType: type))
            }
            notes.append("\(abs(pct))% \(pct < 0 ? "lighter" : "heavier")")
        case .setLoad(_, let loadLb):
            row.shown.target = .load(lb: loadLb)
            notes.append("\(poundsText(loadLb)) lb")
        case .skipDay, .moveDay:
            break
        }
        guard !notes.isEmpty else { return }
        row.change = ([row.change].compactMap { $0 } + notes).joined(separator: " · ")
    }
}
