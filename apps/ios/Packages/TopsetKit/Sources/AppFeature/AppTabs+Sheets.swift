import History
import Onboarding
import Programs
import Proposals
import SwiftUI

extension AppTabs {
    /// What each sheet shows. Screens without their own navigation get a
    /// stack and a button to close them.
    @ViewBuilder
    func content(for sheet: AppSheet) -> some View {
        switch sheet {
        case .review(let id): ProposalReviewScreen(proposalID: id, onRoute: open)
        case .editProposal(let id): ProposalEditorScreen(proposalID: id)
        case .connectAI: ConnectAIFlow()
        case .importHistory: ImportHistoryFlow()
        case .reports: closable(ReportsScreen())
        case .report(let id): closable(ReportLookupScreen(id: id))
        case .changeLog: closable(ChangeLogScreen { id in self.sheet = .review(id) })
        case .exercise(let id):
            NavigationStack {
                ExerciseScreen(exerciseID: id)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close", systemImage: "xmark") { self.sheet = nil }
                        }
                    }
            }
        }
    }

    private func closable(_ screen: some View) -> some View {
        NavigationStack {
            screen.toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { self.sheet = nil }
                }
            }
        }
    }
}

/// Screens AppFeature opens over the tabs for any feature that asks.
enum AppSheet: Identifiable, Hashable {
    case review(String)
    case editProposal(String)
    case exercise(String)
    case connectAI
    case importHistory
    case changeLog
    case reports
    case report(String)

    var id: Self { self }
}
