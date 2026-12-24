import Foundation
import SwiftUI

/// What a tab's screen is built from. The tab is built again only when one of these changes.
nonisolated struct TabInputs: Equatable, Sendable {
    /// The day and time the tabs show; `AppTabs.freshenNow()` moves it on.
    var now: Date
    var athleteID: String
    var reduceMotion: Bool
    /// The new-program sheet Programs has open: a `ProgramStart`'s id.
    var programStart: String?
    /// Today asked History to open its calendar.
    var calendarAsked = false
    /// A workout or run rides above the tab bar, where History's search would sit.
    var bottomTaken = false
}

/// One tab, left alone while `AppTabs` changes around it. `AppTabs` holds which
/// tab, sheet and workout is open, so SwiftUI runs its body on every tab switch,
/// sheet and workout; without this each of those built all four tabs again and
/// read the database for each one, on the main thread, in the middle of the tap.
///
/// `content` runs in this view's own body, so what it reads from sync redraws
/// this tab and no other. Closures it is given are not compared: they must
/// read only state that stays current, or something in `inputs`.
struct SteadyTab<Content: View>: View, Equatable {
    let inputs: TabInputs
    @ViewBuilder let content: () -> Content

    var body: some View { content() }

    // Nonisolated, because SwiftUI looks the comparison up while it runs, and one
    // tied to the main actor can go unfound: the tab is then built every time.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool { lhs.inputs == rhs.inputs }
}
