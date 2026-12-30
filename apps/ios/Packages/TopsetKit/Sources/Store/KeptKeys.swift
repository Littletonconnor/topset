import Foundation

/// Every name the app saves something under outside its database, sorted by
/// what becomes of it. All of the lifter's own go to their account, so signing
/// out and back in finds everything. `pnpm check:repo` fails on a name that is
/// in neither list.
enum KeptKeys {
    /// About training: goals, answers and what the app learned. Delete all data takes these too.
    static let training: Set<String> = [
        "weight.goal", "weight.offered", "weight.changedAt",
        "sore.lifts", "sore.changedAt",
        "bringUp.run",
        "ownSets.memory", "ownSets.changedAt",
        "maxDay.run", "maxDay.changedAt", "maxSteps.answered",
        "cardio.weeklyTarget", "cardio.choices", "run.walking", "run.treadmill",
        "run.stride.walk", "run.stride.run",
        "coach.memory",
        "checkIn.openedAt", "blockCheckIn.answeredAt",
        "workout.taken", "editSets.kept", "keptPlans",
        "shortWorkouts.wholeByID", "shortWorkouts.running", "missedDays.until", "timeOff.wentOn",
        "home.wholeDay", "home.shortPick",
        "reminders.usualStart", "sleep.starts",
        "health.runs.settled", "health.runs.lateHeart",
    ]

    /// How the lifter likes the app, and what it has already told them. Kept through Delete all data.
    static let choices: Set<String> = [
        "today.starter.done", "today.waiting.hidden", "guide.tried", "reminders.askedAt", "weeklySummary.offered",
        "run.speaks", "programs.follow-rest-setting", "cardioSpan", "liftSpan",
        "askAI.client", "export.format", "export.range",
        "health.runs.skipped", "push-ups-added",
        "friends.fullBar.seen", "friends.joined.seen", "friends.trail.behind",
    ]

    /// The start of names that carry an id: a check-in's answers, a deck being played, an import's names.
    static let trainingStarts = [
        "checkIn.opened.", "checkIn.answered.", "blockCheckIn.", "deck-run-", "import.answers.", "workout.unstarted.",
    ]

    /// About this phone, not the lifter: what sync has done, what iOS was asked, launch switches.
    static let phoneOnly: Set<String> = [
        "sync.restoreThrough", "sync.restoreTouched", "sync.restoreRunning",
        "kept.sent", "kept.takenBack", "kept.readThrough", "kept.readAt", "kept.files", "kept.held", "kept.deleted",
        "health.asked", "watch.received", "watch.recordings", "liveWorkout.place", "inviteLink",
        "membership.memory", "app.topset.distribution", "testServer.session", "features.latest", "launch.finished",
        "TopsetServer", "TopsetSeed", "TopsetScreen", "TopsetAppearance", "TopsetFresh",
    ]

    static func isKept(_ key: String) -> Bool { isTraining(key) || choices.contains(key) }

    static func isTraining(_ key: String) -> Bool {
        training.contains(key) || trainingStarts.contains { key.hasPrefix($0) }
    }
}
