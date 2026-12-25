import Foundation
import Observation
import Training
import WatchKit
import WatchSync
import os

/// The Watch app's state. Every tap writes the Watch's own log and shows at
/// once; the phone hears in the background, now or when it is back in reach.
@Observable
public final class WristModel {
    private static let logger = Logger(subsystem: "app.topset.Topset", category: "watch")

    private(set) var log: WristLog
    /// True until the running rest ends.
    private(set) var isResting = false
    /// The set just logged, while the lifter says how hard it was.
    private(set) var asking: String?
    /// Start was tapped and the phone hasn't answered yet.
    private(set) var isStarting = false
    /// The phone didn't answer Start.
    private(set) var startFailed = false
    let heart = HeartSession()

    @ObservationIgnored private let wire = WatchWire()
    @ObservationIgnored private let file: WristFile
    @ObservationIgnored private var restEnds: Date?
    @ObservationIgnored private var restEnd: Task<Void, Never>?

    init(file: WristFile = WristFile(url: .applicationSupportDirectory.appending(path: "wrist-log.json"))) {
        self.file = file
        log = file.read() ?? WristLog()
        useSettings()
    }

    /// Opens the link to the phone and picks up a workout left running.
    func start() {
        Task {
            wire.activate()
            for await event in wire.events {
                switch event {
                case .changed: sayHello()
                case .received(let data): receive(data)
                case .failed: if isStarting { startMissed() }
                }
            }
        }
        settle()
    }

    /// Asks the phone how things stand, and hands it anything still waiting.
    func sayHello() { send(log.batch) }

    private func receive(_ data: Data) {
        do {
            let state = try JSONDecoder().decode(PhoneState.self, from: data)
            log.take(state)
        } catch {
            Self.logger.error("Phone's word unreadable: \(error.localizedDescription, privacy: .public)")
            return
        }
        useSettings()
        if log.workout != nil { isStarting = false }
        if asking.map({ log.workout?.row($0)?.isLogged != true }) ?? false { asking = nil }
        settle()
    }

    /// The lifter's unit and scale, which every number on screen reads.
    private func useSettings() {
        guard let phone = log.phone else { return }
        WeightUnitSetting.shared.unit = phone.unit
        EffortScaleSetting.shared.scale = phone.countsRepsLeft ? .repsLeft : .rpe
    }

    /// Makes a change, then tells the phone.
    private func change(_ body: (inout WristLog) -> Void) {
        body(&log)
        settle()
        send(log.batch)
    }

    /// Saves, and brings the rest timer and the Health session in line with the log.
    private func settle() {
        if !file.write(log) { Self.logger.error("Workout not saved on the Watch") }
        followRest()
        followHeart()
    }

    private func send(_ batch: WatchBatch) {
        do {
            let data = try JSONEncoder().encode(batch)
            wire.send(data)
            // Delivered by the system even if this message is missed or the phone is away.
            if !batch.commands.isEmpty { wire.queue(data) }
        } catch {
            Self.logger.error("Could not send: \(error.localizedDescription, privacy: .public)")
        }
    }
}

/// What the lifter taps.
extension WristModel {
    var workout: WorkoutCopy? { log.workout }

    func startWorkout() {
        isStarting = true
        startFailed = false
        var batch = log.batch
        batch.startedAt = .now
        send(batch)
        Task {
            try? await Task.sleep(for: .seconds(8))
            if isStarting { startMissed() }
        }
    }

    private func startMissed() {
        isStarting = false
        startFailed = true
        WKInterfaceDevice.current().play(.failure)
    }

    func logSet(_ row: WorkoutCopy.Row, _ figure: SetInput) {
        var done = false
        change { done = $0.log(row, figure: figure) }
        WKInterfaceDevice.current().play(done ? .success : .failure)
        if done, row.asksEffort { asking = row.id }
    }

    func rate(_ rpe: Double?) {
        defer { asking = nil }
        guard let rpe, let row = asking.flatMap({ workout?.row($0) }) else { return }
        change { $0.rate(row, rpe: rpe) }
    }

    func undoLast() {
        asking = nil
        change { $0.undoLast() }
    }

    func addSet() {
        guard let lift = (workout?.next ?? workout?.lastLogged)?.liftID else { return }
        change { $0.addSet(to: lift) }
    }

    func skipLift() {
        guard let lift = workout?.next?.liftID else { return }
        change { $0.add(.skip(liftID: lift)) }
    }

    func extendRest() { change { $0.extendRest(by: 15) } }

    func endRest() { change { $0.endRest() } }

    func finish() {
        asking = nil
        change { $0.finish() }
    }

    func closeSummary() {
        heart.clear()
        change { $0.clearSummary() }
    }
}

extension WristModel {
    /// Taps the wrist when the rest is over. The Health session keeps the app running for it.
    private func followRest() {
        let ends = workout?.restEndsAt.flatMap { $0 > .now ? $0 : nil }
        guard ends != restEnds else { return }
        restEnds = ends
        restEnd?.cancel()
        isResting = ends != nil
        guard let ends else { return }
        restEnd = Task {
            try? await Task.sleep(for: .seconds(max(0, ends.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            restEnds = nil
            isResting = false
            WKInterfaceDevice.current().play(.notification)
        }
    }

    /// Measures while a workout runs. Ended here or on the phone, it is saved
    /// to Apple Health; thrown away, it is not.
    private func followHeart() {
        if let last = heart.workoutID, last != workout?.id {
            guard let measured = heart.release() else { return followHeart() }
            let name = log.summary.flatMap { $0.workoutID == last ? $0.name : nil }
            Task {
                let saved = await heart.end(measured, savingAs: name)
                if name != nil, saved == nil { change { $0.add(.trouble(.saveHealth), workoutID: last) } }
                change { $0.add(.saved(healthID: saved), workoutID: last) }
            }
        } else if let workout, heart.workoutID == nil {
            Task {
                switch await heart.begin(workout.id, at: workout.startedAt) {
                case .measuring: change { $0.add(.recording, workoutID: workout.id) }
                case .failed: change { $0.add(.trouble(.startHealth), workoutID: workout.id) }
                case .notNow: break
                }
            }
        }
    }
}
