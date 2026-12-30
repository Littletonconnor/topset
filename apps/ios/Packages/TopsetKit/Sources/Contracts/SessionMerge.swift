import Foundation

/// Puts two phones' changes to one workout together, so neither saves over
/// the other. `base` is the workout both started from, as the server held it;
/// `mine` is this phone's; `theirs` is what the server holds now.
///
/// - A set logged on either phone is kept.
/// - A change one phone made stays. Where both changed the same numbers of the
///   same set, this phone's stay: its change reaches the server last.
/// - A set one phone deleted goes, unless the other changed it since.
/// - A workout finished on either phone is finished.
///
/// With no `base`, nothing says who deleted what, so every set is kept.
public struct SessionMerge: Sendable {
    let base: SessionRecord?
    let mine: SessionRecord
    let theirs: SessionRecord

    public init(base: SessionRecord?, mine: SessionRecord, theirs: SessionRecord) {
        self.base = base
        self.mine = mine
        self.theirs = theirs
    }

    public var merged: SessionRecord {
        var result = mine
        let fields = Fields(base: base, mine: mine, theirs: theirs)
        result.name = fields.pick(\.name)
        result.localDate = fields.pick(\.localDate)
        result.tz = fields.pick(\.tz)
        result.startedAt = fields.pick(\.startedAt)
        result.note = fields.pick(\.note)
        result.healthWorkoutId = fields.pick(\.healthWorkoutId)
        result.bodyweightLb = mine.bodyweightLb ?? theirs.bodyweightLb
        result.status = fields.either(\.status, is: .completed)
        result.endedAt = endedAt(fields)
        if mine.programId == nil {
            result.programId = theirs.programId
            result.versionId = theirs.versionId
            result.dayKey = theirs.dayKey
            result.week = theirs.week
        }
        result.exercises = exercises
        return result
    }

    /// Finished on both phones since the base, it ended at the later one.
    private func endedAt(_ fields: Fields<SessionRecord>) -> Date? {
        if base?.status != .completed, let here = mine.endedAt, let there = theirs.endedAt { return max(here, there) }
        return fields.pick(\.endedAt)
    }

    private var exercises: [SessionExerciseRecord] {
        let sides = Sides(base: base?.exercises, mine: mine.exercises, theirs: theirs.exercises)
        let kept = sides.ids.compactMap { id -> SessionExerciseRecord? in
            let own = sides.mine[id]
            let other = sides.theirs[id]
            guard var result = own ?? other else { return nil }
            if let own, let other {
                result = Self.exercise(Fields(base: sides.base[id], mine: own, theirs: other))
            }
            result.sets = Self.sets(base: sides.base[id]?.sets, mine: own?.sets ?? [], theirs: other?.sets ?? [])
            // Removed on one phone, with nothing new in it on the other. An empty lift both hold stays.
            let removed = result.sets.isEmpty && (own == nil || other == nil)
            return removed ? nil : result
        }
        var ordered = sides.ordered(kept) { ($0.sets.first?.completedAt ?? .distantFuture) }
        var seen: Set<SetID> = []
        for index in ordered.indices {
            ordered[index].position = index + 1
            // The server takes each set id once in a workout.
            ordered[index].sets.removeAll { !seen.insert($0.id).inserted }
        }
        return ordered
    }

    private static func exercise(_ fields: Fields<SessionExerciseRecord>) -> SessionExerciseRecord {
        var result = fields.mine
        result.exerciseId = fields.pick(\.exerciseId)
        result.slotKey = fields.mine.slotKey ?? fields.theirs.slotKey
        result.superset = fields.pick(\.superset)
        result.note = fields.pick(\.note)
        result.run = fields.pick(\.run)
        result.circuit = fields.pick(\.circuit)
        return result
    }

    private static func sets(
        base: [LoggedSetRecord]?, mine: [LoggedSetRecord], theirs: [LoggedSetRecord]
    ) -> [LoggedSetRecord] {
        let sides = Sides(base: base, mine: mine, theirs: theirs)
        let kept = sides.ids.compactMap { id -> LoggedSetRecord? in
            let before = sides.base[id]
            guard let own = sides.mine[id], let other = sides.theirs[id] else {
                // On one phone only: logged there, or deleted on the other.
                guard let only = sides.mine[id] ?? sides.theirs[id] else { return nil }
                return before.map { $0.trained == only.trained } == true ? nil : only
            }
            return set(Fields(base: before, mine: own, theirs: other))
        }
        var ordered = sides.ordered(kept, by: \.completedAt)
        for index in ordered.indices { ordered[index].position = index + 1 }
        return ordered
    }

    /// The numbers go together, so the result is a set one of the phones showed; its RPE is a change of its own.
    private static func set(_ fields: Fields<LoggedSetRecord>) -> LoggedSetRecord {
        var result = fields.mine
        let numbers = fields.pick(\.trained.numbers)
        result.type = numbers.type
        result.loadLb = numbers.loadLb
        result.loadInDoubt = numbers.loadInDoubt
        result.reps = numbers.reps
        result.durationS = numbers.durationS
        result.distanceM = numbers.distanceM
        result.rpe = fields.pick(\.rpe)
        result.completedAt = fields.pick(\.completedAt)
        result.editCount = max(fields.mine.editCount, fields.theirs.editCount)
        return result
    }
}

/// One record as each side has it, and whose value a field takes.
private struct Fields<Record> {
    let base: Record?
    let mine: Record
    let theirs: Record

    /// Theirs when only they changed it, else mine.
    func pick<Value: Equatable>(_ field: KeyPath<Record, Value>) -> Value {
        guard let base else { return mine[keyPath: field] }
        return mine[keyPath: field] == base[keyPath: field] ? theirs[keyPath: field] : mine[keyPath: field]
    }

    /// The same for a field that may be empty: with no base, whichever has something in it.
    func pick<Value: Equatable>(_ field: KeyPath<Record, Value?>) -> Value? {
        guard let base else { return mine[keyPath: field] ?? theirs[keyPath: field] }
        return mine[keyPath: field] == base[keyPath: field] ? theirs[keyPath: field] : mine[keyPath: field]
    }

    /// `value` when either side has it, else mine.
    func either<Value: Equatable>(_ field: KeyPath<Record, Value>, is value: Value) -> Value {
        theirs[keyPath: field] == value ? value : mine[keyPath: field]
    }
}

/// The rows of a list as each side has them, by id.
private struct Sides<Row: Identifiable> where Row.ID: Sendable {
    let base: [Row.ID: Row]
    let mine: [Row.ID: Row]
    let theirs: [Row.ID: Row]
    /// Every id on either phone, mine first.
    let ids: [Row.ID]
    private let mineOrder: [Row.ID]
    private let theirOrder: [Row.ID]
    /// This phone put the rows in another order since the base.
    private let reordered: Bool

    init(base: [Row]?, mine: [Row], theirs: [Row]) {
        let byID = { (rows: [Row]) in Dictionary(rows.map { ($0.id, $0) }) { first, _ in first } }
        self.base = byID(base ?? [])
        self.mine = byID(mine)
        self.theirs = byID(theirs)
        mineOrder = mine.map(\.id)
        theirOrder = theirs.map(\.id)
        let own = self.mine
        let before = (base ?? []).map(\.id)
        let known = Set(before)
        ids = mineOrder + theirOrder.filter { own[$0] == nil }
        reordered = mineOrder.filter(known.contains) != before.filter { own[$0] != nil }
    }

    /// `rows` in the order of the phone that moved them, each row only the
    /// other phone has after the one it followed there. Two rows added in
    /// the same place go by `time`.
    func ordered(_ rows: [Row], by time: (Row) -> Date) -> [Row] {
        let lead = reordered ? mineOrder : theirOrder
        let follow = reordered ? theirOrder : mineOrder
        let byID = Dictionary(rows.map { ($0.id, $0) }) { first, _ in first }
        var result = lead.compactMap { byID[$0] }
        let leading = Set(lead)
        let following = Set(follow)
        for (place, id) in follow.enumerated() where !leading.contains(id) {
            guard let row = byID[id] else { continue }
            let earlier = Set(follow[..<place])
            var index = (result.lastIndex { earlier.contains($0.id) }).map { $0 + 1 } ?? 0
            while index < result.count, !following.contains(result[index].id), time(result[index]) <= time(row) {
                index += 1
            }
            result.insert(row, at: index)
        }
        return result
    }
}

extension SessionExerciseRecord: Identifiable {}
extension LoggedSetRecord: Identifiable {}
