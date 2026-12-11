import Activities
import Contracts
import DesignSystem
import Health
import History
import Home
import Logging
import Onboarding
import Programs
import Proposals
import Settings
import Store
import SwiftData
import SwiftUI

/// The floating Liquid Glass tab bar, one navigation stack per tab, and the
/// live workout over everything. Features ask to go somewhere by naming a
/// route; this view decides what that opens, so features never depend on
/// each other.
struct AppTabs: View {
    let athlete: Athlete
    let version: String
    let sync: SyncService
    let health: HealthService
    let permissions: SystemPermissions
    /// Where onboarding's last step asked to go; opened once, then cleared.
    @Binding var handoff: OnboardingResult?
    let onDeleteAccount: () -> Void

    @Environment(\.modelContext) var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(NotificationRouter.self) private var notifications: NotificationRouter?
    @State var selection: AppTab = .home
    @State var workout: Workout?
    @State var sheet: AppSheet?
    @State private var programStart: ProgramStart?

    var body: some View {
        TabView(selection: $selection) {
            Tab(AppTab.home.title, systemImage: AppTab.home.symbol, value: .home) {
                HomeScreen(offersHealth: health.isAvailable && !health.hasAsked, onRoute: open)
            }
            Tab(AppTab.programs.title, systemImage: AppTab.programs.symbol, value: .programs) {
                ProgramsScreen(newProgram: $programStart, onRoute: open)
            }
            Tab(AppTab.history.title, systemImage: AppTab.history.symbol, value: .history) {
                HistoryScreen()
            }
            Tab(AppTab.you.title, systemImage: AppTab.you.symbol, value: .you) {
                SettingsScreen(version: version, syncStatus: sync.status, permissions: permissions, onRoute: open)
            }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .review(let id):
                ProposalReviewScreen(proposalID: id, onRoute: open)
            case .editProposal(let id):
                ProposalEditorScreen(proposalID: id)
            case .connectAI:
                ConnectAIFlow()
            case .reports:
                NavigationStack {
                    ReportsScreen()
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { self.sheet = nil }
                            }
                        }
                }
            case .report(let id):
                NavigationStack {
                    ReportLookupScreen(id: id)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { self.sheet = nil }
                            }
                        }
                }
            case .changeLog:
                NavigationStack {
                    ChangeLogScreen()
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { self.sheet = nil }
                            }
                        }
                }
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
        .fullScreenCover(item: $workout) { workout in
            WorkoutFlow(workout: workout, athlete: athlete) { close() }
        }
        .onAppear {
            // A workout left running when the app was closed opens again.
            workout = WorkoutLog(context: context).activeWorkout()
            if workout == nil { WorkoutActivity.end() }
            sync.schedule()
            openHandoff()
            writeWidgets()
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active: Task { await refreshHealth() }
            case .background:
                writeWidgets()
                WeeklySummary.schedule(in: context)
                sync.schedule(after: .zero)
            default: break
            }
        }
        .onOpenURL { url in
            if let link = DeepLink(url: url) { open(link) }
        }
        .onChange(of: notifications?.link) {
            guard let link = notifications?.link else { return }
            notifications?.link = nil
            open(link)
        }
    }

    func open(_ route: HomeRoute) {
        let log = WorkoutLog(context: context)
        switch route {
        case .startWorkout: workout = log.start()
        case .resumeWorkout: workout = log.activeWorkout()
        case .programs: selection = .programs
        case .startDay(let day): workout = log.start(day, for: athlete)
        case .review(let id): sheet = .review(id)
        case .exercise(let id): sheet = .exercise(id)
        case .connectHealth: connectHealth()
        case .connectAI: sheet = .connectAI
        case .report(let id): sheet = .report(id)
        }
    }

    func open(_ route: ProgramsRoute) {
        switch route {
        case .review(let id): sheet = .review(id)
        case .exercise(let id): sheet = .exercise(id)
        case .startDay(let day): workout = WorkoutLog(context: context).start(day, for: athlete)
        }
    }

    func open(_ route: ProposalsRoute) {
        switch route {
        case .edit(let id): sheet = .editProposal(id)
        }
    }

    func open(_ route: SettingsRoute) {
        switch route {
        case .connectAI: sheet = .connectAI
        case .changeLog: sheet = .changeLog
        case .deleteAccount: onDeleteAccount()
        }
    }

    /// Opens what onboarding's last step picked: the builder or Ask your AI.
    private func openHandoff() {
        guard let handoff else { return }
        self.handoff = nil
        switch handoff {
        case .buildProgram:
            selection = .programs
            programStart = .build
        case .askAI:
            selection = .programs
            programStart = .ask
        case .home:
            break
        }
    }

    private func close() {
        workout = nil
        sync.schedule()
        afterWorkout()
    }
}

/// Screens AppFeature opens over the tabs for any feature that asks.
enum AppSheet: Identifiable, Hashable {
    case review(String)
    case editProposal(String)
    case exercise(String)
    case connectAI
    case changeLog
    case reports
    case report(String)

    var id: Self { self }
}
