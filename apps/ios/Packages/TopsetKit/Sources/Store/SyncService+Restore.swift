import APIClient
import Contracts
import Foundation
import SwiftData
import os

/// Welcome back: signing in to an account that has training brings it all
/// back. The profile, settings and gyms come during sign-in, so setup is
/// skipped; past workouts follow in the background, newest first, while Home
/// shows a Restoring line. A restore cut short (the app closed, the network
/// went) carries on from where it stopped the next time the app is active.
extension SyncService {
    /// Where the next page of workouts ends, kept so a restore resumes; absent when none is due.
    static let restoreKey = "sync.restoreThrough"
    /// The lifts restored so far whose figures still need working out, kept with the cursor.
    static let touchedKey = "sync.restoreTouched"
    /// The workout that came back running, until its plan is back too.
    static let runningKey = "sync.restoreRunning"

    /// Writes a returning lifter onto the phone and starts bringing back
    /// their workouts, programs and reports.
    public func welcomeBack(
        _ restored: ReturningLifter, account: Profile.Account, signIn: Athlete.SignIn, today: Date = .now
    ) {
        Profile(context: container.mainContext).restore(restored, account: account, signIn: signIn)
        // A day ahead, so a workout logged today in a time zone ahead of this phone's comes too.
        let through = LocalDate.adding(days: 1, to: LocalDate.string(for: today))
        defaults.set(through, forKey: Self.restoreKey)
        KeptValues(defaults).forgetAccount()
        Diagnostics.note("history restore started", area: "sync")
        restoreHistory()
    }

    /// Carries on with a restore that is due, unless one is running or there is no account,
    /// after giving workouts back their program days once this launch.
    func restoreHistory() {
        linkProgramDaysOnce()
        continueRestoring()
    }

    /// Carries on with a restore that is due, unless one is running or there is no account.
    func continueRestoring() {
        guard restoring == nil, let configuration, let through = defaults.string(forKey: Self.restoreKey) else {
            return
        }
        restoredSoFar = 0
        restoring = Task { [weak self] in
            await self?.restore(through: through, configuration: configuration)
            await self?.engine.setRestoring(false)
            self?.restoring = nil
            self?.restoredSoFar = nil
        }
    }

    /// Once a launch, gives finished workouts that came back without their
    /// program day that day again, so a phone restored before days were sent
    /// shows its program's progress, and sends them so the account agrees.
    func linkProgramDaysOnce() {
        guard configuration != nil else { return }
        Task { [weak self] in
            guard let self, await engine.linkProgramDaysOnce() > 0 else { return }
            schedule()
        }
    }

    /// Stops a running restore and forgets the rest, as signing out does.
    func stopRestoring() async {
        defaults.removeObject(forKey: Self.restoreKey)
        defaults.removeObject(forKey: Self.touchedKey)
        defaults.removeObject(forKey: Self.runningKey)
        let running = restoring
        running?.cancel()
        await running?.value
        await engine.forgetLibraryPull()
    }

    private func restore(through first: String, configuration: SyncConfiguration) async {
        var through = first
        do {
            let api = try await configuration.api()
            // Programs and the lifter's own exercises first, so restored workouts read with their names.
            await engine.forgetLibraryPull()
            await engine.setRestoring(true)
            try await engine.pullLibrary(using: api, now: .now)
            try await engine.restoreMetrics(using: api)
            while !Task.isCancelled {
                let page = try await engine.restorePage(through: through, using: configuration.api())
                let touched = Set(defaults.stringArray(forKey: Self.touchedKey) ?? []).union(page.touched)
                defaults.set(touched.sorted(), forKey: Self.touchedKey)
                if let running = page.running { defaults.set(running, forKey: Self.runningKey) }
                restoredSoFar = (restoredSoFar ?? 0) + page.restored
                guard let earlier = page.earlier, !Task.isCancelled else { break }
                through = earlier
                defaults.set(through, forKey: Self.restoreKey)
            }
            guard !Task.isCancelled else { return }
            try await linkImports(using: configuration.api())
            // Workouts from phones that never sent their program day get it back by name.
            if await engine.linkProgramDays() > 0 { schedule() }
            // Once, at the end: each lift's figures read its whole history, so working
            // them out per page would repeat the same lift for every page it appears in.
            await rebuildStats(for: Set(defaults.stringArray(forKey: Self.touchedKey) ?? []))
            planBackRunning()
            defaults.removeObject(forKey: Self.restoreKey)
            defaults.removeObject(forKey: Self.touchedKey)
            Diagnostics.note("history restored", area: "sync", ["workouts": .int(restoredSoFar ?? 0)])
        } catch AuthError.signedOut, APIError.unauthorized {
            status = .needsSignIn
        } catch  where Outbox.isCancellation(error) || Task.isCancelled {
            return
        } catch {
            // Offline or the server busy: tried again each minute the app is open, from where it stopped.
            SyncEngine.log.error("History restore paused: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "sync.restore-history")
        }
    }

    /// The sets still to do of a workout that came back running. After the figures, which its weights are read from.
    private func planBackRunning() {
        guard let id = defaults.string(forKey: Self.runningKey) else { return }
        let context = container.mainContext
        let log = WorkoutLog(context: context, defaults: defaults)
        log.planBack(id, for: Profile(context: context).current())
        defaults.removeObject(forKey: Self.runningKey)
        // One of its lifts may have been begun, or it finished, while the rest was on its way.
        if let workout = log.workout(id) {
            UnstartedLifts.keep(workout, in: defaults)
        } else {
            UnstartedLifts.forget(id, in: defaults)
        }
    }

    /// Works out each lift's next target and best again. The bests, which
    /// read each lift's whole history, are found on the sync actor; the main
    /// actor then runs the progression rule one lift at a time with a yield
    /// between, reading only the latest workouts, so the screen keeps drawing.
    func rebuildStats(for exercises: Set<String>) async {
        let bests = await engine.bests(for: exercises)
        let mainThreadMs = await WorkoutLog.rebuildStatsTogether(for: exercises, bests: bests, in: container)
        Diagnostics.note(
            "stats rebuilt", area: "sync", ["lifts": .int(exercises.count), "main_thread_ms": .double(mainThreadMs)])
    }
}
