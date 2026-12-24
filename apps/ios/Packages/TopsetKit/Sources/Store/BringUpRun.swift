import Contracts
import Foundation
import Training

/// Six weeks of bringing up a muscle in the running program, kept on this
/// phone: when it started, the program to go back to, and each lift's best set
/// at the start.
public struct BringUpRun: Codable, Hashable, Sendable {
    public var programID: String
    /// The muscles coming up, as `BlockChoices.Focus` spells them.
    var muscleNames: [String]
    public var startedAt: Date
    /// The program before, and as the change left it.
    var before: ProgramSpec
    var after: ProgramSpec
    /// Each lift's best recent set when it started, by exercise.
    var starts: [String: GoalSet]

    static let key = "bringUp.run"
    static let days = BringUp.weeks * 7

    /// - Parameter starts: each lift's best recent set, which the end compares with.
    public init(_ trade: BringUpTrade, programID: String, startedAt: Date = .now, starts: [String: GoalSet]) {
        self.programID = programID
        muscleNames = trade.muscles.map(\.rawValue)
        self.startedAt = startedAt
        before = trade.before
        after = trade.after
        self.starts = starts
    }

    public var muscles: [BlockChoices.Focus] { muscleNames.compactMap(BlockChoices.Focus.init(rawValue:)) }

    /// The run in this program, while the program still has its sets: undoing the
    /// change, or starting another program, ends it.
    public static func current(for program: Program, defaults: UserDefaults = .standard) -> BringUpRun? {
        guard let run = read(defaults), run.programID == program.id, let plan = program.current?.plan,
            plan.focus == run.after.focus, plan.days != run.before.days
        else { return nil }
        return run
    }

    /// 1 to 6.
    public func week(at date: Date = .now, calendar: Calendar = .current) -> Int {
        min(BringUp.weeks, max(0, daysIn(at: date, calendar: calendar)) / 7 + 1)
    }

    /// The six weeks are over.
    public func isDone(at date: Date = .now, calendar: Calendar = .current) -> Bool {
        daysIn(at: date, calendar: calendar) >= Self.days
    }

    /// The muscles' sets a week before it started and now.
    public var gains: [BringUpTrade.Gain] {
        muscles.map { .init(muscle: $0, from: $0.sets(in: before.days), to: $0.sets(in: after.days)) }
    }

    /// Its last day.
    public var endsOn: Date { startedAt.addingTimeInterval(Double(Self.days - 1) * 86_400) }

    private func daysIn(at date: Date, calendar: Calendar) -> Int {
        let start = calendar.startOfDay(for: startedAt)
        return calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day ?? 0
    }

    /// The muscles coming up and the ones that gave sets for them.
    var moved: [MuscleGroup] {
        let exercise = { (id: String) in Catalog.exercise(id)?.input }
        let now = Dictionary(
            uniqueKeysWithValues: PlanVolume.weekly(after.days, exercise: exercise).map { ($0.group, $0.sets) })
        let gave = PlanVolume.weekly(before.days, exercise: exercise).filter { $0.sets > now[$0.group] ?? 0 }
        return muscles.map(\.group) + gave.map(\.group)
    }

    // MARK: On this phone

    static func read(_ defaults: UserDefaults) -> BringUpRun? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return Diagnostics.attempt { try JSONDecoder().decode(BringUpRun.self, from: data) }
    }

    func save(_ defaults: UserDefaults) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(self) }) else { return }
        defaults.set(data, forKey: Self.key)
    }

    /// The program ran out and started again as a new one: the run goes with it.
    static func follow(from old: String, to new: String, defaults: UserDefaults) {
        guard var run = read(defaults), run.programID == old else { return }
        run.programID = new
        run.save(defaults)
    }
}

extension BringUpRun {
    /// The program with its sets put back. What the lifter changed since stays
    /// as they left it, and a muscle that came up keeps enough sets to hold
    /// what it gained, even one that had almost none before.
    public func even(_ plan: ProgramSpec) -> ProgramSpec {
        var even = plan
        even.focus = before.focus
        even.days = plan.days.map(restored)
        for muscle in muscles {
            let hold = (muscle.sets(in: after.days) * BringUp.held).rounded()
            for slot in plan.days.flatMap(\.prescriptions) where muscle.isTrained(by: slot.exerciseID) {
                guard muscle.sets(in: even.days) < hold else { break }
                even.keep(slot, from: plan)
            }
        }
        return even
    }

    private func restored(_ day: ProgramDay) -> ProgramDay {
        guard let old = before.days.first(where: { $0.dayKey == day.dayKey }),
            let raised = after.days.first(where: { $0.dayKey == day.dayKey })
        else { return day }
        var day = day
        let isOrdered = day.prescriptions.map(\.slotKey) == raised.prescriptions.map(\.slotKey)
        day.prescriptions = day.prescriptions.compactMap { slot in
            guard let was = raised.prescriptions.first(where: { $0.slotKey == slot.slotKey }), was.sets == slot.sets
            else { return slot }
            guard let first = old.prescriptions.first(where: { $0.slotKey == slot.slotKey }) else { return nil }
            var slot = slot
            slot.sets = first.sets
            return slot
        }
        guard isOrdered else { return day }
        let order = old.prescriptions.map(\.slotKey)
        let place = { (slot: Prescription) in order.firstIndex(of: slot.slotKey) ?? order.count }
        day.prescriptions.sort { place($0) < place($1) }
        return day
    }
}

extension ProgramSpec {
    /// Puts a slot back as another version of this plan has it.
    fileprivate mutating func keep(_ slot: Prescription, from plan: ProgramSpec) {
        if let at = locate(slot.slotKey) {
            days[at.day].prescriptions[at.slot].sets = slot.sets
        } else if let day = plan.locate(slot.slotKey)?.day, days.indices.contains(day) {
            days[day].prescriptions.append(slot)
        }
    }
}
