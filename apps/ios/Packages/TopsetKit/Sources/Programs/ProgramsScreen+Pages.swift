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
        }
    }
}
