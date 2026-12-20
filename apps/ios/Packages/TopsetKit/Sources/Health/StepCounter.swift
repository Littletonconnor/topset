import CoreMotion
import Foundation
import Store
import Training
import os

/// Counts steps through the phone's motion coprocessor during a run or walk,
/// and keeps the lifter's learned stride (one for runs, one for walks) on the
/// phone. On a treadmill steps are the distance; outside they teach the stride.
@MainActor
final class StepCounter {
    private nonisolated static let log = Logger(subsystem: "app.topset.Topset", category: "health")
    private let pedometer = CMPedometer()
    private var running = false

    /// Starts counting from `start`; each reading is the total since then and
    /// arrives on the main actor.
    func start(from start: Date, onSteps: @escaping @MainActor (Int, Double?, Date) -> Void) {
        guard CMPedometer.isStepCountingAvailable(), !running else { return }
        running = true
        pedometer.startUpdates(
            from: start,
            withHandler: Self.handler { steps, metres, date in
                Task { @MainActor in onSteps(steps, metres, date) }
            })
    }

    func stop() {
        guard running else { return }
        running = false
        pedometer.stopUpdates()
    }

    /// Core Motion calls this off the main thread, so it is built outside the
    /// main actor and reads the data there.
    private nonisolated static func handler(_ onSteps: @escaping @Sendable (Int, Double?, Date) -> Void)
        -> CMPedometerHandler
    {
        { data, error in
            if let error {
                StepCounter.log.error("Step counting failed: \(error.localizedDescription, privacy: .public)")
                Task { @MainActor in Diagnostics.report(error, area: "health.run_steps") }
                return
            }
            guard let data else { return }
            onSteps(data.numberOfSteps.intValue, data.distance?.doubleValue, data.endDate)
        }
    }

    private static func key(walking: Bool) -> String { walking ? "run.stride.walk" : "run.stride.run" }

    static func stride(walking: Bool) -> StepStride {
        guard let data = UserDefaults.standard.data(forKey: key(walking: walking)),
            let stride = try? JSONDecoder().decode(StepStride.self, from: data)
        else { return StepStride(walking: walking) }
        return stride
    }

    /// Adds what a run or walk taught: outdoor stretches, or a treadmill's own
    /// distance typed over what the steps made of it.
    static func learn(walking: Bool, _ stretches: [StepStride.Stretch], weight: Double = 1) {
        guard !stretches.isEmpty else { return }
        var stride = stride(walking: walking)
        stride.learn(stretches, weight: weight)
        do {
            UserDefaults.standard.set(try JSONEncoder().encode(stride), forKey: key(walking: walking))
        } catch {
            log.error("Stride save failed: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "health.run_stride")
        }
        Diagnostics.note(
            "stride learned", area: "health", ["stretches": .int(stretches.count), "walking": .bool(walking)])
    }
}
