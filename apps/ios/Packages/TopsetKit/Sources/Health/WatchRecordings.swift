import Foundation
import Store

/// The workouts the Apple Watch is measuring and will save to Apple Health
/// itself. The phone leaves them alone until the Watch says it saved them, or
/// until enough time has passed that it won't, so each is in Health once.
struct WatchRecordings {
    static let key = "watch.recordings"
    /// How long after its end a workout waits for the Watch.
    static let patience: TimeInterval = 1800
    let defaults: UserDefaults

    private var ids: [String] { defaults.stringArray(forKey: Self.key) ?? [] }

    func add(_ workoutID: String) {
        guard !ids.contains(workoutID) else { return }
        // A few at most are ever open; old ones left behind go.
        defaults.set(Array((ids + [workoutID]).suffix(10)), forKey: Self.key)
    }

    func remove(_ workoutID: String) {
        defaults.set(ids.filter { $0 != workoutID }, forKey: Self.key)
    }

    func holds(_ workoutID: String, endedAt: Date?, now: Date = .now) -> Bool {
        guard ids.contains(workoutID) else { return false }
        return now.timeIntervalSince(endedAt ?? now) < Self.patience
    }
}
