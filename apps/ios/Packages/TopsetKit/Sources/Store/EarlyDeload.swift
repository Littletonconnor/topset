import Contracts
import Foundation
import SwiftData
import Training

/// A lighter week offered, never forced, when two or more lifts stall in the
/// same calendar week: half the sets, 10% lighter. On a program it can
/// become next week's sessions in one tap; without one it says what to do.
/// Offered on the workout's summary, then once more with how the week went.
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
    /// That week has begun, with no workout in it yet.
    public var isUnderWay = false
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

    /// What the lighter week is, and when.
    public var detail: String {
        let weights = lighter ?? String(localized: "lighter weights")
        guard week == nil else {
            return String(localized: "Take next week lighter: up to 3 fewer sets a lift, and \(weights).")
        }
        return EffortScale.current == .rpe
            ? String(localized: "Take this week lighter: up to 3 fewer sets a lift, and \(weights). Stop at RPE 6.")
            : String(
                localized:
                    "Take this week lighter: up to 3 fewer sets a lift, and \(weights). Stop with 4 or more reps left.")
    }

    /// "Back Squat at about 225 lb"; nil for a lift with no weight.
    var lighter: String? {
        guard let lighterLb, let name = names.first else { return nil }
        return String(localized: "\(name) at about \(loadLabel(lighterLb))")
    }

    /// The first stalled lift's next load, as the lighter week takes it down to what the lifter's gym can load.
    static func lighter(_ stats: ExerciseStats?, gym: GymInput) -> Double? {
        guard let stats, let next = stats.nextLoadLb, next > 0, let lift = Catalog.exercise(stats.exerciseID),
            lift.tracking != .assistedReps
        else { return nil }
        return Loads.snap(next * Double(100 + loadPct) / 100, loadingType: lift.loadingType, gym: gym)
    }

    /// Half a slot's sets, at most 3 fewer, never below one.
    static func setsDelta(_ sets: Int) -> Int {
        -min(3, sets / 2)
    }
}

extension CheckInBuilder {
    /// The gym weights round to: the lifter's own, or the usual plates.
    private var gym: GymInput {
        var descriptor = FetchDescriptor<Athlete>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        let athlete = Diagnostics.attempt { try context.fetch(descriptor) }?.first
        return athlete?.defaultGym?.input ?? WeightUnit.current.standardGym
    }

    /// The offer after the lifts that stalled in a span of days, or nil: fewer than two of them, the lifter
    /// already answered, or the program is lighter around then anyway. While losing weight a flat lift is the
    /// win, not a stall.
    /// - Parameter next: the running program and its week that would run lighter; nil with no program.
    func lighterOffer(
        stalledIn span: DateInterval, next: (program: Program, week: Int)?, at date: Date
    ) -> EarlyDeload? {
        // Building up to a max day already has its own light week.
        guard WeightGoal.running(defaults, at: date)?.direction != .lose, MaxDayRun.current(defaults, at: date) == nil
        else { return nil }
        let descriptor = FetchDescriptor<ExerciseStats>(
            predicate: #Predicate { $0.stalledAt != nil }, sortBy: [SortDescriptor(\.exerciseID)])
        let sore = SoreLift.resting(defaults)
        let stalled = (Diagnostics.attempt { try context.fetch(descriptor) } ?? []).filter { stats in
            guard !sore.contains(stats.exerciseID), let at = stats.stalledAt, at >= span.start, at < span.end
            else { return false }
            guard let answered = stats.stallAnsweredAt else { return true }
            return at.timeIntervalSince(answered) > EarlyDeload.quiet
        }
        .sorted { ($0.stalledAt ?? date) < ($1.stalledAt ?? date) }
        guard stalled.count >= EarlyDeload.stalls else { return nil }
        var offer = EarlyDeload(
            exerciseIDs: stalled.map(\.exerciseID), names: stalled.map(\.name), programID: nil, week: nil,
            lighterLb: EarlyDeload.lighter(stalled.first, gym: gym))
        if let next, let calendar = next.program.calendar {
            let planned = next.program.current?.plan.deload?.weeks ?? []
            guard !planned.contains(next.week - 1), !planned.contains(next.week) else { return nil }
            if next.week <= calendar.weeks {
                offer.programID = next.program.id
                offer.week = next.week
                offer.isUnderWay = calendar.week(of: date) == next.week
            }
        }
        return offer
    }
}

extension WorkoutLog {
    /// The lighter week to offer once a workout is done, from the lifts that stalled this calendar week.
    public func earlyDeload(at date: Date = .now, defaults: UserDefaults = .standard) -> EarlyDeload? {
        guard let week = Calendar.iso.dateInterval(of: .weekOfYear, for: date) else { return nil }
        let running = ProgramBook(context: context).activeProgram().flatMap { program in
            program.calendar.flatMap {
                $0.hasStarted(now: date) ? (program: program, week: $0.week(of: date) + 1) : nil
            }
        }
        return CheckInBuilder(context: context, defaults: defaults).lighterOffer(
            stalledIn: week, next: running, at: date)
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
