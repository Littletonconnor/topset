import Activities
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
        case .importFile(let url): ImportHistoryFlow(file: url)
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

    /// A `topset://` link, or a file shared to Topset (an export from another
    /// app), which opens the import.
    func openURL(_ url: URL) {
        if url.isFileURL {
            sheet = .importFile(url)
        } else if let link = DeepLink(url: url) {
            open(link)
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
    /// An export shared to Topset from another app.
    case importFile(URL)
    case changeLog
    case reports
    case report(String)

    var id: Self { self }
}
