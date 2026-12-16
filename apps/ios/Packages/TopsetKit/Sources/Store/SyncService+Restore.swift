import APIClient
import Contracts
import Foundation
import SwiftData

/// Welcome back: signing in to an account that has training brings it all
/// back. The profile, settings and gyms come during sign-in, so setup is
/// skipped; past workouts follow in the background, newest first, while Home
/// shows a Restoring line. A restore cut short (the app closed, the network
/// went) carries on from where it stopped the next time the app is active.
extension SyncService {
    /// Where the next page of workouts ends, kept so a restore resumes; absent when none is due.
    static let restoreKey = "sync.restoreThrough"

    /// Writes a returning lifter onto the phone and starts bringing back
    /// their workouts, programs and reports.
    public func welcomeBack(
        _ restored: ReturningLifter, account: Profile.Account, signIn: Athlete.SignIn, today: Date = .now
    ) {
        Profile(context: container.mainContext).restore(restored, account: account, signIn: signIn)
        // A day ahead, so a workout logged today in a time zone ahead of this phone's comes too.
        let through = LocalDate.adding(days: 1, to: LocalDate.string(for: today))
        defaults.set(through, forKey: Self.restoreKey)
        Diagnostics.note("history restore started", area: "sync")
        restoreHistory()
    }

    /// Carries on with a restore that is due, unless one is running or there is no account.
    func restoreHistory() {
        guard restoring == nil, let configuration, let through = defaults.string(forKey: Self.restoreKey) else {
            return
        }
        restoredSoFar = 0
        restoring = Task { [weak self] in
            await self?.restore(through: through, configuration: configuration)
            self?.restoring = nil
            self?.restoredSoFar = nil
        }
    }

    /// Stops a running restore and forgets the rest, as signing out does.
    func stopRestoring() async {
        defaults.removeObject(forKey: Self.restoreKey)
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
            try await engine.pullLibrary(using: api, now: .now)
            while !Task.isCancelled {
                let page = try await engine.restorePage(through: through, using: configuration.api())
                await rebuildStats(for: page.touched)
                restoredSoFar = (restoredSoFar ?? 0) + page.restored
                guard let earlier = page.earlier, !Task.isCancelled else { break }
                through = earlier
                defaults.set(through, forKey: Self.restoreKey)
            }
            guard !Task.isCancelled else { return }
            defaults.removeObject(forKey: Self.restoreKey)
            Diagnostics.note("history restored", area: "sync", ["workouts": .int(restoredSoFar ?? 0)])
        } catch AuthError.signedOut, APIError.unauthorized {
            status = .needsSignIn
        } catch  where Outbox.isCancellation(error) || Task.isCancelled {
            return
        } catch {
            // Offline or the server busy: the next time the app is active picks it up from `through`.
            SyncEngine.log.error("History restore paused: \(String(describing: error), privacy: .public)")
            Diagnostics.report(error, area: "sync.restore-history")
        }
    }

    /// Works out each lift's next target and records again, one lift at a
    /// time with a yield between, so the screen keeps drawing.
    private func rebuildStats(for exercises: Set<String>) async {
        let log = WorkoutLog(context: container.mainContext)
        for id in exercises.sorted() {
            log.rebuildStats(for: [id])
            await Task.yield()
        }
        log.save()
    }
}
