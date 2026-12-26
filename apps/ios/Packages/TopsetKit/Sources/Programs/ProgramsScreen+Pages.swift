import DesignSystem
import Foundation
import Store
import SwiftUI

/// The pages that open from the tab.
extension ProgramsScreen {
    @ViewBuilder
    func destination(_ path: ProgramsPath) -> some View {
        switch path {
        case .library:
            LibraryScreen(onCopy: { copying = $0 }, onRunAgain: { runningAgain = $0 }, onDelete: delete)
        case .changeLog:
            ChangeLogScreen(
                onReview: { onRoute(.review(proposalID: $0)) },
                onStart: { newProgram = $0 })
        case .together: togetherPage()
        case .cardioTarget:
            CardioTargetScreen(onStart: { onRoute(.trackRun) }, onRemove: offerTarget)
        }
    }

    /// Undo for the weekly cardio target just removed.
    private func offerTarget(_ old: Int) {
        toast = .undo(String(localized: "Weekly target removed")) {
            UserDefaults.standard.set(old, forKey: CardioTargetWeek.key)
        }
    }
}
