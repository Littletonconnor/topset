import Foundation
import HealthKit
import Store
import Training

/// Gives a run, class or other cardio that ended with no heart rate the readings that
/// reached Apple Health since: a watch or band saves them once its own app
/// syncs, often after the lifter tapped Save.
@MainActor
struct LateHeartRate {
    /// The runs filled in so far and how many readings each had, so more of
    /// them arriving later count too. Kept on the phone.
    static let key = "health.runs.lateHeart"

    let store: HKHealthStore
    let log: WorkoutLog
    /// The lifter's zones, for the time in each.
    let zones: HeartZones
    var defaults = UserDefaults.standard

    /// Returns how many runs changed.
    func fill(now: Date) async -> Int {
        let late = defaults.dictionary(forKey: Self.key) as? [String: Int] ?? [:]
        let runs = log.runsAwaitingHeart(
            since: now.addingTimeInterval(-Double(LateHeart.days) * 86_400), late: late)
        var filled = late.filter { id, _ in runs.contains { $0.workoutID == id } }
        var changed = 0
        for run in runs {
            guard let seconds = run.seconds else { continue }
            let heart = LateHeart(
                beats: await beats(from: run.startedAt, seconds: seconds), seconds: seconds,
                splits: run.splits.map(\.split.seconds), zones: zones)
            guard let heart, heart.readings > filled[run.workoutID] ?? 0,
                log.addHeart(heart, toRun: run.workoutID)
            else { continue }
            filled[run.workoutID] = heart.readings
            changed += 1
        }
        if filled != late { defaults.set(filled, forKey: Self.key) }
        if changed > 0 { Diagnostics.note("late heart rate added", area: "health", ["count": .int(changed)]) }
        return changed
    }

    /// Every reading saved during the run. None when Health is locked with the
    /// phone or the lifter didn't allow heart rate; the next refresh asks again.
    private func beats(from start: Date, seconds: Double) async -> [RunSplitter.Beat] {
        let during = HKQuery.predicateForSamples(withStart: start, end: start.addingTimeInterval(seconds))
        let query = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: HKQuantityType(.heartRate), predicate: during)],
            sortDescriptors: [SortDescriptor(\.startDate)])
        let unit = HKUnit.count().unitDivided(by: .minute())
        let samples: [HKQuantitySample]
        do {
            samples = try await query.result(for: store)
        } catch {
            Diagnostics.report(error, area: "health.late-heart")
            return []
        }
        return samples.map {
            RunSplitter.Beat(
                at: $0.startDate.timeIntervalSince(start), bpm: $0.quantity.doubleValue(for: unit))
        }
    }
}
