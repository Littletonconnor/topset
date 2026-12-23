import Contracts
import Store
import SwiftData
import SwiftUI

extension AppTabs {
    /// Debug builds launched with -TopsetScreen open that tab, sheet or the
    /// live workout, for CI screenshots.
    func openTour() {
        guard let screen = ScreenTour.current else { return }
        // "history-day" opens the History tab, "programs-program" Programs.
        if let tab = AppTab(rawValue: String(screen.prefix { $0 != "-" })) {
            selection = tab
        } else if ScreenTour.page(in: "settings") != nil {
            selection = .you
        } else if screen.hasPrefix("workout"), workout == nil {
            let day = ProgramBook(context: context).activeProgram()?.current?.plan.days.first
            let log = WorkoutLog(context: context)
            workout = day.map { log.start($0, for: athlete) } ?? log.start()
        } else if screen == "exercise" {
            sheet = .exercise("barbell-bench-press")
        } else if screen == "changelog" {
            sheet = .changeLog
        } else if screen.hasPrefix("friend-invite") {
            sheet = .friendInvite("DEM0R1LEY1")
        } else if screen == "checkin" {
            Task { await openLatestCheckIn() }
        } else if screen == "connect" {
            sheet = .connectAI
        } else if screen == "review",
            let draft = Diagnostics.attempt({ try context.fetch(ProgramQuery.pendingProposals()) })?.first
        {
            sheet = .review(draft.id)
        }
    }
}

extension AppTabs {
    /// A block that ended starts the next one, as its check-in said: the review
    /// is worked out off the main actor, the start written here. Then a
    /// program day logged before its start moves the start.
    func catchUpProgram() async {
        let ended = await BlockReviewer.ended(in: context.container, at: .now)
        let book = ProgramBook(context: context)
        if let ended { book.startNextBlock(ended) }
        book.catchUpEarlyStart()
    }
}
