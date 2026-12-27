import Contracts
import Foundation
import SwiftData
import Training

/// A lighter week offered, never forced, when two or more lifts stall in the
/// same calendar week: half the sets, 10% lighter. On a program it can
/// become next week's sessions in one tap; without one it says what to do.
/// The server offers the same to the lifter's AI in get_training_summary.
public struct EarlyDeload: Hashable, Sendable {
    /// The stalled lifts, by exercise id, oldest stall first.
    public var exerciseIDs: [String]
    /// Their names, in the same order.
    public var names: [String]
    /// The program and its week that would run lighter; nil without a
    /// program, or when the program ends this week.
    public var programID: String?
    public var week: Int?
    /// What the first stalled lift comes down to that week; nil when it has no weight.
    public var lighterLb: Double?

    /// Lifts stalled in one week that make a deload worth offering.
    public static let stalls = 2
    /// The load taken off every set, in percent.
    public static let loadPct = -10
    /// A lift that was in an answered offer counts again after this long.
    static let quiet: TimeInterval = 14 * 86_400

    /// "Back Squat and Bench Press stalled this week."
    public var headline: String {
        let joined =
            names.count <= 2
            ? names.joined(separator: " and ")
            : names.dropLast().joined(separator: ", ") + " and " + (names.last ?? "")
        return String(localized: "\(joined) stalled this week.")
    }

    /// "3 lifts stalled this week", where there is no room for their names.
    public var count: String {
        names.count == 1
            ? String(localized: "1 lift stalled this week")
            : String(localized: "\(names.count) lifts stalled this week")
    }

    /// What the lighter week is, and when.
    public var detail: String {
        let weights = weights
        guard week == nil else {
            return String(localized: "Take next week lighter: up to 3 fewer sets a lift, and \(weights).")
        }
        return EffortScale.current == .rpe
            ? String(localized: "Take this week lighter: up to 3 fewer sets a lift, and \(weights). Stop at RPE 6.")
            : String(
                localized:
                    "Take this week lighter: up to 3 fewer sets a lift, and \(weights). Stop with 4 or more reps left.")
    }

    /// "Back Squat at about 225 lb".
    private var weights: String {
        guard let lighterLb, let name = names.first else { return String(localized: "lighter weights") }
        return String(localized: "\(name) at about \(loadLabel(lighterLb))")
    }

    /// The first stalled lift's next load, as the lighter week takes it down.
    static func lighter(_ stats: ExerciseStats?) -> Double? {
        guard let stats, let next = stats.nextLoadLb, next > 0, let lift = Catalog.exercise(stats.exerciseID),
            lift.tracking != .assistedReps
        else { return nil }
        return Loads.snap(next * Double(100 + loadPct) / 100, loadingType: lift.loadingType)
    }

    /// Half a slot's sets, at most 3 fewer, never below one.
    static func setsDelta(_ sets: Int) -> Int {
        -min(3, sets / 2)
    }
}

extension WorkoutLog {
    /// The early deload to offer today, or nil: fewer than two lifts stalled
    /// this week, the lifter already answered, or the program has a deload
    /// this week or next. While losing weight a flat lift is the win, not a stall.
    public func earlyDeload(at date: Date = .now, defaults: UserDefaults = .standard) -> EarlyDeload? {
        // Building up to a max day already has its own light week.
        guard WeightGoal.running(defaults, at: date)?.direction != .lose, MaxDayRun.current(defaults, at: date) == nil,
            let week = Calendar.iso.dateInterval(of: .weekOfYear, for: date)
        else { return nil }
        let descriptor = FetchDescriptor<ExerciseStats>(
            predicate: #Predicate { $0.stalledAt != nil }, sortBy: [SortDescriptor(\.exerciseID)])
        let sore = SoreLift.resting(defaults)
        let stalled = (Diagnostics.attempt { try context.fetch(descriptor) } ?? []).filter { stats in
            guard !sore.contains(stats.exerciseID), let at = stats.stalledAt, week.contains(at) else { return false }
            guard let answered = stats.stallAnsweredAt else { return true }
            return at.timeIntervalSince(answered) > EarlyDeload.quiet
        }
        .sorted { ($0.stalledAt ?? date) < ($1.stalledAt ?? date) }
        guard stalled.count >= EarlyDeload.stalls else { return nil }
        var offer = EarlyDeload(
            exerciseIDs: stalled.map(\.exerciseID), names: stalled.map(\.name), programID: nil, week: nil,
            lighterLb: EarlyDeload.lighter(stalled.first))
        if let program = ProgramBook(context: context).activeProgram(), let calendar = program.calendar,
            calendar.hasStarted(now: date)
        {
            let now = calendar.week(of: date)
            let planned = program.current?.plan.deload?.weeks ?? []
            guard !planned.contains(now), !planned.contains(now + 1) else { return nil }
            if now + 1 <= calendar.weeks {
                offer.programID = program.id
                offer.week = now + 1
            }
        }
        return offer
    }

    /// "Not now": the offer goes away, and its lifts wait two weeks before
    /// they count toward another.
    public func answer(_ offer: EarlyDeload, at date: Date = .now) {
        for id in offer.exerciseIDs {
            ExerciseStatsQuery.stats(for: id, in: context)?.stallAnsweredAt = date
        }
        save()
        Diagnostics.note("early deload answered", area: "progression", ["lifts": .int(offer.exerciseIDs.count)])
    }
}

extension ProgramBook {
    /// Makes the offer's week a deload: every day that week runs half its
    /// sets, 10% lighter, as "This week only" changes the change log can
    /// undo one day at a time. Returns the changes written.
    @discardableResult
    public func takeDeload(_ offer: EarlyDeload, at date: Date = .now) -> [SessionOverride] {
        WorkoutLog(context: context).answer(offer, at: date)
        guard let id = offer.programID, let week = offer.week, let program = findProgram(id),
            let plan = program.current?.plan
        else { return [] }
        var written: [SessionOverride] = []
        for day in plan.days {
            let ramped = ramped(day, in: program, week: week)
            var changes: [AdjustOp] = [.scaleLoad(slotKey: nil, pct: EarlyDeload.loadPct)]
            for slot in ramped.prescriptions where EarlyDeload.setsDelta(slot.sets) < 0 {
                changes.append(.changeSets(slotKey: slot.slotKey, delta: EarlyDeload.setsDelta(slot.sets)))
            }
            let override = SessionOverride(week: week, dayKey: day.dayKey, changes: changes, at: date)
            override.program = program
            context.insert(override)
            let entry = ChangeEntry(
                action: .overrideAdded, actorName: Actor.you.name, title: "You: \(day.name), week \(week) deload",
                detail: Self.summary(of: changes, in: day), programID: program.id, at: date)
            entry.overrideID = override.id
            context.insert(entry)
            written.append(override)
        }
        upload(program, at: date)
        save()
        Diagnostics.note("early deload taken", area: "progression", ["days": .int(written.count)])
        return written
    }
}
