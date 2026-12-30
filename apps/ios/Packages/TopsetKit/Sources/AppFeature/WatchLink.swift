import Activities
import Foundation
import Health
import Logging
import Observation
import Settings
import Store
import SwiftData
import Training
import WatchSync

/// The phone's end of the Apple Watch app: sends the running workout after
/// every change, and writes what the lifter does on the Watch. iOS starts
/// Topset in the background for a message from the Watch, so this runs from
/// launch with no screen.
@MainActor
@Observable
final class WatchLink {
    static let receivedKey = "watch.received"
    /// Counts the workouts finished on the Watch or from "still running": the tabs put the workout away when it goes up.
    private(set) var finishes = 0

    @ObservationIgnored let container: ModelContainer
    @ObservationIgnored private let wire = WatchWire()
    @ObservationIgnored fileprivate let sync: SyncService
    @ObservationIgnored private let health: HealthService
    @ObservationIgnored private let router: NotificationRouter
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var lastSent: PhoneState?
    @ObservationIgnored private var sending: Task<Void, Never>?
    @ObservationIgnored private var finished: PhoneState.Finished?
    /// The workout the Watch started, so the phone doesn't open the Watch app for it.
    @ObservationIgnored private var startedThere: String?

    init(
        container: ModelContainer, sync: SyncService, health: HealthService, router: NotificationRouter,
        defaults: UserDefaults = .standard
    ) {
        self.container = container
        self.sync = sync
        self.health = health
        self.router = router
        self.defaults = defaults
    }

    /// `link`, started: the form a scene's stored state takes.
    static func opened(_ link: WatchLink) -> WatchLink {
        link.start()
        return link
    }

    /// Opens the link and follows both sides from here on. Returns at once.
    private func start() {
        Task {
            wire.activate()
            for await event in wire.events {
                switch event {
                case .changed: send()
                case .received(let data): await receive(data)
                case .failed: break
                }
            }
        }
        Task {
            for await _ in NotificationCenter.default.notifications(named: ModelContext.didSave) { sendSoon() }
        }
    }

    /// Several saves in a row, as one tap can make, send once.
    private func sendSoon() {
        guard sending == nil, wire.hasWatchApp else { return }
        sending = Task {
            try? await Task.sleep(for: .milliseconds(50))
            sending = nil
            send()
        }
    }

    /// Tells the Watch how things stand, unless it was told the same already.
    private func send(always: Bool = false) {
        guard wire.hasWatchApp else { return }
        let state = state()
        if !always, let lastSent, lastSent.says(state) { return }
        openThere(state.workout)
        lastSent = state
        do {
            let data = try JSONEncoder().encode(state)
            wire.send(data)
            try wire.leave(data)
        } catch {
            Diagnostics.report(error, area: "watch.send")
        }
    }

    /// A workout just started on the phone opens on the wrist, already measuring.
    private func openThere(_ workout: WorkoutCopy?) {
        guard let workout, workout.id != lastSent?.workout?.id, workout.id != startedThere,
            Date.now.timeIntervalSince(workout.startedAt) < 60
        else { return }
        Task { await health.openWatchApp() }
    }

    func state(now: Date = .now) -> PhoneState {
        let context = container.mainContext
        let athlete = Profile(context: context).current()
        let unit = athlete?.preferences?.units ?? .pounds
        var state = PhoneState(
            sentAt: now, received: received, unit: unit, countsRepsLeft: EffortScale(athlete?.experience) == .repsLeft,
            gym: athlete?.defaultGym?.input ?? unit.standardGym)
        // Finished on the phone: the Watch sums up what it last saw running.
        if let last = lastSent?.workout?.id, last != finished?.workoutID,
            WorkoutLog(context: context).workout(last)?.status == .completed
        {
            finished = PhoneState.Finished(workoutID: last, bests: [])
        }
        state.finished = finished
        if let workout = WorkoutLog(context: context).activeWorkout() {
            state.workout = WatchWorkout.copy(of: workout, athlete: athlete)
        } else {
            state.today = QuickStart.today(in: context, now: now)
        }
        return state
    }

    fileprivate var received: [String: Int] {
        defaults.dictionary(forKey: Self.receivedKey) as? [String: Int] ?? [:]
    }

    private func receive(_ data: Data) async {
        do {
            await take(try JSONDecoder().decode(WatchBatch.self, from: data))
        } catch {
            Diagnostics.report(error, area: "watch.receive")
        }
        send(always: true)
    }

    /// Does what the Watch asks, each command once.
    func take(_ batch: WatchBatch, now: Date = .now) async {
        let context = container.mainContext
        guard !holds(batch, in: context) else {
            Diagnostics.note("watch commands left waiting", area: "watch", ["count": .int(batch.commands.count)])
            return
        }
        let commands = batch.commands(after: received[batch.watch] ?? 0)
        if let last = commands.last {
            // Finish comes after the sets before it in the batch.
            let changed = WatchWorkout.apply(commands, in: context, now: now)
            for command in commands { await follow(command) }
            var numbers = received
            numbers[batch.watch] = last.number
            defaults.set(numbers, forKey: Self.receivedKey)
            Diagnostics.note("watch commands taken", area: "watch", ["count": .int(commands.count)])
            if !changed.isEmpty { await WorkoutLog(context: context).refigure(Set(changed)) }
            sync.schedule()
        }
        if batch.asksToStart(now: now), let workout = QuickStart.start(in: context, now: now) {
            startedThere = workout.id
            router.link = .workout
            Diagnostics.note("workout started on watch", area: "watch")
        }
    }

    private func follow(_ command: WatchCommand) async {
        switch command.action {
        case .finish: await finish(command.workoutID, at: command.madeAt)
        case .recording: health.watchIsRecording(command.workoutID)
        case .saved(let healthID): await health.watchSaved(command.workoutID, as: healthID)
        case .trouble(let trouble): Diagnostics.report(WatchTrouble(kind: trouble), area: "watch.\(trouble.rawValue)")
        case .set, .addSet, .skip, .rest: break
        }
    }

    /// Finish on "Upper B is still running". One finished meanwhile, or with
    /// no working set left to save, stays as it is.
    func finishLeftRunning(_ workoutID: String, at now: Date = .now) async {
        guard let workout = WorkoutLog(context: container.mainContext).workout(workoutID),
            workout.status == .inProgress, WorkoutLog.hasWorkingSet(in: workout)
        else { return }
        await finish(workoutID, at: now)
        Diagnostics.note("workout finished from notification", area: "workout")
    }

    private func finish(_ workoutID: String, at date: Date) async {
        // The workout's screen goes first, so none draws a workout about to change or go.
        finishes += 1
        await Task.yield()
        let context = container.mainContext
        guard let result = WatchWorkout.finish(workoutID, at: date, in: context) else { return }
        finished = PhoneState.Finished(workoutID: result.workoutID, bests: result.bests.map(\.name))
        WidgetRefresh.start(in: context)
        WorkoutReminders.update(in: context)
        await health.exportWorkouts(since: Date.now.addingTimeInterval(-86_400))
        await BackgroundSync.send(sync)
    }
}

extension WatchLink {
    /// What was done on the Watch stays there, to be sent again, while this phone has nowhere to put it: nobody is
    /// signed in, or the workout is still on its way back from the account.
    private func holds(_ batch: WatchBatch, in context: ModelContext) -> Bool {
        guard Profile(context: context).current() != nil else { return true }
        guard sync.restoredSoFar != nil else { return false }
        let log = WorkoutLog(context: context)
        return batch.commands(after: received[batch.watch] ?? 0).contains { log.workout($0.workoutID) == nil }
    }
}

/// Something that failed on the Watch, which can't report it itself.
nonisolated struct WatchTrouble: Error {
    let kind: WatchCommand.Trouble
}
