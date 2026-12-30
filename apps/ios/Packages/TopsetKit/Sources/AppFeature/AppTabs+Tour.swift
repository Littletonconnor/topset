import Contracts
import Settings
import Store
import SwiftData
import SwiftUI

extension AppTabs {
    /// Debug builds launched with -TopsetScreen open that tab, sheet or the
    /// live workout, for CI screenshots.
    func openTour() {
        guard let screen = ScreenTour.current else { return }
        // "history-day" opens the History tab, "programs-program" Train.
        if let tab = AppTab(rawValue: String(screen.prefix { $0 != "-" })) {
            selection = tab
        } else if ScreenTour.page(in: "settings") != nil {
            selection = .you
        } else if screen.hasPrefix("workout"), workout == nil {
            let day = ProgramBook(context: context).activeProgram()?.current?.plan.days.first
            let log = WorkoutLog(context: context)
            workout = day.map { log.start($0, for: athlete) } ?? log.start()
        } else if let page = ScreenTour.page(in: "guide").flatMap(GuidePage.init(rawValue:)) {
            practice = PracticeStart(page: page)
        } else {
            sheet = tourSheet(screen)
            if screen == "own-sets" { Task { await openOwnSets() } }
            if screen == "max-steps" { Task { await openMaxSteps() } }
            if screen == "week" { Task { await openWeekPage() } }
        }
    }

    /// Needs a lifter with a finished week, such as stuck, or in a program's last week, such as last-week.
    private func openWeekPage() async {
        sheet = await CheckInBuilder.due(in: context.container, at: .now).map(AppSheet.week)
    }

    /// Needs a lifter with a number to go back to, such as the own-sets seed.
    private func openOwnSets() async {
        sheet = await OwnSetsReader.due(in: context.container, at: .now).map(AppSheet.ownSets)
    }

    /// Needs a lifter whose maxes are ready to step up, such as the percent seed.
    private func openMaxSteps() async {
        sheet = await MaxSteps.due(in: context.container, at: .now).map(AppSheet.maxSteps)
    }

    /// The sheet a screen's name opens; nil for a name with none.
    private func tourSheet(_ screen: String) -> AppSheet? {
        switch screen {
        case "health": return .health
        case "gym": return .gym
        case "about-you": return .aboutYou
        case "import": return .importHistory
        case "exercise": return .exercise("barbell-bench-press")
        case "changelog": return .changeLog
        case "connect": return .connectAI
        case "bring-up": return ProgramBook(context: context).activeProgram().map { .bringUp($0.id) }
        case "max-day", "max-day-weeks": return .maxDay
        case "first-month": return .firstMonth
        case "hiit": return .hiit
        case "weight-goal": return .weight
        case "way-back": return SoreLift.due().map { .wayBack($0.id) }
        case "review":
            let drafts = Diagnostics.attempt { try context.fetch(ProgramQuery.pendingProposals()) }
            return (drafts?.first).map { .review($0.id) }
        default:
            if screen.hasPrefix("shared-program") { return .sharedProgram("DEM0MAYA01") }
            if screen.hasPrefix("workout-sender") { return .workoutSender("DEM0R1LEY2") }
            return screen.hasPrefix("friend-invite") ? .friendInvite("DEM0R1LEY1") : nil
        }
    }
}

extension AppTabs {
    /// A finish the app was closed on is carried through. A program waiting for its first day takes over on it. One that ended
    /// starts again, as What's next? said: the review is worked out off
    /// the main actor, the start written here. Then a program day logged before
    /// its start moves the start, and
    /// programs from before the rest setting counted down follow it, once. Main lifts with no goal get Topset's.
    func catchUpProgram() async {
        // First, so a program that ended starts again at the maxes its last workout showed.
        WorkoutLog(context: context).hearUnheard()
        ProgramBook(context: context).startWaiting()
        let ended = await BlockReviewer.ended(in: context.container, at: .now)
        let book = ProgramBook(context: context)
        if let ended { book.startNextBlock(ended) }
        book.catchUpEarlyStart()
        book.followRestSetting()
        await book.setMissingGoals()
    }
}
