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
        /// Another exercise takes its place. The row says nothing more: the
        /// "This week only" card above it names both.
        var swapped = false
        /// It joined this week from another day of the program.
        var joined = false
        /// Its weight is not the planned one this week.
        var reweighed = false
        /// Never logged, with no weight to open at: the lifter picks the first one.
        var firstTime = false
        /// "1 set fewer", "Was 3 sets at 185 lb", or nil when there is nothing to say.
        var change: String?

        var id: String { planned.slotKey }
        var isChanged: Bool { skipped || swapped || reweighed || change != nil }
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
    ///   - opening: the day as its workout would open, which gives each lift's
    ///     sets and load; nil shows the plan as written, for a week gone by.
    ///   - firstTime: the lifts, by slot key, whose first weight the lifter picks this week.
    ///   - before: the same without this week's changes, so a new weight can name the old one.
    ///   - days: the program's days, which a lift from another day is read from.
    ///   - gym: the lifter's, which a lighter weight is rounded to.
    init(
        day: ProgramDay,
        deload: PlanDeload?,
        changes: [AdjustOp],
        opening: ProgramDay? = nil,
        firstTime: Set<String> = [],
        before: ProgramDay? = nil,
        days: [ProgramDay] = [],
        gym: GymInput = WeightUnit.current.standardGym
    ) {
        var rows = day.prescriptions.map { prescription in
            let planned = PlanWeek.prescription(prescription, deload: deload, gym: gym)
            return Row(planned: planned, shown: planned)
        }
        var whole: Whole?
        for change in changes {
            switch change {
            case .addFromDay(let dayKey, let slotKey, let sets):
                let from = days.first { $0.dayKey == dayKey }
                if let row = Self.joined(slotKey, sets: sets, from: from), !rows.contains(where: { $0.id == slotKey }) {
                    rows.append(row)
                }
            case .skipDay:
                whole = .rest
            case .moveDay(let to):
                whole = ProgramBook.date(from: to).map(Whole.moved)
            default:
                for index in rows.indices where change.slotKey.map({ $0 == rows[index].id }) ?? true {
                    Self.apply(change, to: &rows[index], gym: gym)
                }
            }
        }
        for prescription in opening?.prescriptions ?? [] {
            guard let index = rows.firstIndex(where: { $0.id == prescription.slotKey }) else { continue }
            rows[index].shown = prescription
            rows[index].firstTime = firstTime.contains(prescription.slotKey)
        }
        for index in rows.indices where rows[index].reweighed && !rows[index].swapped && !rows[index].joined {
            let was = before?.prescriptions.first { $0.slotKey == rows[index].id } ?? rows[index].planned
            rows[index].change = Self.was(was, now: rows[index].shown) ?? rows[index].change
        }
        if let opening, whole != .rest { Self.fit(&rows, to: opening) }
        // As the workout runs them, a joined lift stands where it opens.
        if let order = opening?.prescriptions.map(\.slotKey), rows.contains(where: \.joined) {
            rows = order.compactMap { key in rows.first { $0.id == key } } + rows.filter { !order.contains($0.id) }
        }
        self.rows = rows
        self.whole = whole
    }

    /// True when nothing about this week's day differs from the plan.
    var isAsPlanned: Bool { whole == nil && !rows.contains(where: \.isChanged) }

    /// The exercises the session will run, skipped ones left out.
    var running: [Row] { whole == .rest ? [] : rows.filter { !$0.skipped } }

    /// A max day build-up adds a lift the program doesn't have, and leaves some out in its last week.
    private static func fit(_ rows: inout [Row], to opening: ProgramDay) {
        let runs = Set(opening.prescriptions.map(\.slotKey))
        for index in rows.indices where !runs.contains(rows[index].id) { rows[index].skipped = true }
        let planned = Set(rows.map(\.id))
        for lift in opening.prescriptions where !planned.contains(lift.slotKey) {
            rows.append(Row(planned: lift, shown: lift, joined: true, change: String(localized: "For max day")))
        }
    }

    /// "Was 185 lb", "Was 3 sets at 185 lb"; nil when the weight is the same, or there was none.
    private static func was(_ before: Prescription, now: Prescription) -> String? {
        guard let old = before.target.loadLb, old != now.target.loadLb, let weight = PlanText.heaviest(before) else {
            return nil
        }
        guard before.sets != now.sets else { return String(localized: "Was \(weight)") }
        return before.sets == 1
            ? String(localized: "Was 1 set at \(weight)") : String(localized: "Was \(before.sets) sets at \(weight)")
    }

    private static func joined(_ slotKey: String, sets: Int, from day: ProgramDay?) -> Row? {
        guard let day, var lift = day.prescriptions.first(where: { $0.slotKey == slotKey }) else { return nil }
        lift.sets = sets
        lift.superset = nil
        let from = day.weekday?.name ?? day.name
        return Row(planned: lift, shown: lift, joined: true, change: String(localized: "From \(from)"))
    }

    private static func apply(_ change: AdjustOp, to row: inout Row, gym: GymInput) {
        var notes: [String] = []
        switch change {
        case .skipExercise:
            row.skipped = true
        case .swapExercise(_, let exerciseID):
            row.shown.exerciseID = exerciseID
            // The planned weight belongs to the planned lift: the new one starts
            // from its own history (`opening`), else from the target effort.
            if case .load = row.shown.target { row.shown.target = .rpe }
            row.swapped = true
        case .changeSets(_, let delta):
            row.shown.sets = max(1, row.shown.sets + delta)
            let count = abs(delta)
            notes.append("\(count) \(count == 1 ? "set" : "sets") \(delta > 0 ? "more" : "fewer")")
        case .scaleLoad(_, let pct):
            if case .load(let lb) = row.shown.target {
                let exercise = Catalog.exercise(row.shown.exerciseID)
                row.shown.target = .load(
                    lb: Loads.snap(
                        lb * Double(100 + pct) / 100, loadingType: exercise?.loadingType ?? .machine,
                        gym: gym.forLift(exercise)))
            }
            row.reweighed = true
        case .setLoad(_, let loadLb):
            row.shown.target = .load(lb: loadLb)
            row.reweighed = true
        case .skipDay, .moveDay, .addFromDay:
            break
        }
        guard !notes.isEmpty else { return }
        row.change = ([row.change].compactMap { $0 } + notes).joined(separator: " · ")
    }
}
