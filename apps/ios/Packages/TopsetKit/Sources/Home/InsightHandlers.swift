import Contracts
import Store
import SwiftUI

/// What a tap on an insight does, handed down from Home.
struct InsightHandlers {
    let open: (HomeInsight) -> Void
    let act: (HomeInsight, InsightActionRecord) -> Void
    let answer: (HomeInsight, String) -> Void
    let seen: (HomeInsight) -> Void
    let notNow: (HomeInsight) -> Void
    let pin: (HomeInsight, Bool) -> Void
    let showLess: (HomeInsight) -> Void
    let dismiss: (HomeInsight) -> Void
    let connectAI: () -> Void
    /// The AI that wrote it can take a prompt from the phone.
    let canAsk: (HomeInsight) -> Bool
    /// Opens the author's app with the finding prefilled.
    let ask: (HomeInsight) -> Void
    /// One lift on one day ("2026-12-14"), from the sessions behind a finding.
    let openDay: (_ exerciseID: String, _ day: String) -> Void
}

/// The long-press menu on an insight: the lifter's controls over what their AI shows.
struct InsightMenu: View {
    let insight: HomeInsight
    let handlers: InsightHandlers

    var body: some View {
        Button("Not now", systemImage: "clock") { handlers.notNow(insight) }
        Button(insight.pinned ? "Unpin" : "Pin to Today", systemImage: insight.pinned ? "pin.slash" : "pin") {
            handlers.pin(insight, !insight.pinned)
        }
        Button("Show less like this", systemImage: "hand.thumbsdown") { handlers.showLess(insight) }
        Button("Dismiss", systemImage: "xmark.circle", role: .destructive) { handlers.dismiss(insight) }
    }
}
