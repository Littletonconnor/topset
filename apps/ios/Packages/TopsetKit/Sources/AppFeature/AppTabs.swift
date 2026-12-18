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
    /// For a lifter without an account: sign in from You, or before connecting an AI.
    let signIn: any SignInService
    /// Where onboarding's last step asked to go; opened once, then cleared.
    @Binding var handoff: OnboardingResult?
    /// Signs out, deletes the account or deletes all data: `RootView` closes the tabs first.
    let onLeave: (SettingsRoute) -> Void

    @Environment(\.modelContext) var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(NotificationRouter.self) private var notifications: NotificationRouter?
    @State var selection: AppTab = .home
    @State var workout: Workout?
    /// The running workout while it's closed; it rides above the tab bar.
    @State var minimized: Workout?
    @State var sheet: AppSheet?
    /// A shared export that arrived while a sheet or the workout was open.
    @State var pendingImport: URL?
    @State private var programStart: ProgramStart?
    /// Ask your AI in the workout found no AI: Connect your AI opens once the workout closes.
    @State var connectAfterWorkout = false
    /// The Today card the open sheet or workout zoomed out of; fixed until it closes.
    @State var zoomSource: String?
    /// Keeps Topset running with the phone locked, so the Live Activity can sound the end of a rest.
    @State var liveSession = LiveWorkoutSession()
    @Namespace private var zoom
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        TabView(selection: $selection) {
            Tab(value: AppTab.home) {
                HomeScreen(restoredSoFar: sync.restoredSoFar, onRoute: { openFromHome($0) })
            } label: {
                AppTab.home.label
            }
            Tab(value: AppTab.programs) {
                ProgramsScreen(newProgram: $programStart, onRoute: open)
            } label: {
                AppTab.programs.label
            }
            Tab(value: AppTab.history) {
                HistoryScreen(onAgain: startAgain)
            } label: {
                AppTab.history.label
            }
            Tab(value: AppTab.you) {
                SettingsScreen(version: version, sync: sync, permissions: permissions, onRoute: open)
            } label: {
                AppTab.you.label
            }
        }
        // The bar shrinks while you scroll down, as in Music and Fitness; the workout accessory goes inline beside it.
        .tabBarMinimizeBehavior(.onScrollDown)
        .modifier(WorkoutAccessoryBar(workout: minimized, athlete: athlete) { reopen() })
        .sheet(item: $sheet, onDismiss: { zoomSource = nil }) { content(for: $0).zoomFrom(zoomSource) }
        .fullScreenCover(item: $workout, onDismiss: afterWorkoutCover) { workout in
            WorkoutFlow(workout: workout, athlete: athlete, links: workoutLinks, permissions: permissions) { close() }
                .zoomFrom(zoomSource)
                .onAppear { PerfProbe.mark("resume_workout") }
        }
        .environment(\.zoomNamespace, zoom)
        .onAppear {
            PerfProbe.mark("home_ready")
            // A workout left running when the app was closed opens again.
            workout = WorkoutLog(context: context).activeWorkout()
            if workout == nil { WorkoutActivity.end() }
            sync.schedule()
            openHandoff()
            writeWidgets()
            openTour()
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                WorkoutActivity.clearRestOver()
                // After the first frame: it reads the database, and launch must not wait for it.
                Task { await catchUpProgram() }
                Task { await openSharedImport() }
                Task { await refreshHealth() }
            case .background:
                writeWidgets()
                WeeklySummary.schedule(in: context)
                BackgroundSync.flush(sync)
            default: break
            }
        }
        .task(id: scenePhase) {
            // Back in the app: read what the AI sent meanwhile, then keep reading while it's open.
            if scenePhase == .active { await sync.keepFresh() }
        }
        .onOpenURL { url in openURL(url) }
        .onChange(of: notifications?.link) {
            guard let link = notifications?.link else { return }
            notifications?.link = nil
            open(link)
        }
        .onChange(of: workout?.id) {
            if workout != nil { minimized = nil }
            openPendingImport()
        }
        .onChange(of: sheet) { openPendingImport() }
        .onChange(of: liveSessionKey, initial: true) { followLiveSession() }
        .onDisappear { liveSession.end() }
        .diagnosticsTrail(tab: selection, sheet: sheet, workoutOpen: workout != nil)
    }

    func open(_ route: HomeRoute) {
        let log = WorkoutLog(context: context)
        switch route {
        case .startWorkout: workout = log.start()
        case .programs: selection = .programs
        case .startDay(let day): workout = log.start(day, for: athlete)
        case .review(let id): sheet = .review(id)
        case .exercise(let id): sheet = .exercise(id)
        case .exerciseDay(let id, let day): sheet = .exerciseDay(id, day: day)
        case .connectHealth: connectHealth()
        case .connectAI: sheet = .connectAI
        case .report(let id): sheet = .report(id)
        case .history: selection = .history
        case .body: sheet = .body
        case .startAgain:
            let book = ProgramBook(context: context)
            if let program = book.activeProgram() { book.start(program, on: ProgramCalendar.nextMonday()) }
        case .checkIn(let checkIn): sheet = .checkIn(checkIn)
        case .newProgram(let start):
            selection = .programs
            switch start {
            case .forMe: programStart = .forMe
            case .build: programStart = .build
            case .copy: programStart = .copy
            case .ask: programStart = .ask
            }
        }
    }

    func open(_ route: ProgramsRoute) {
        switch route {
        case .review(let id): sheet = .review(id)
        case .exercise(let id): sheet = .exercise(id)
        case .startDay(let day): workout = WorkoutLog(context: context).start(day, for: athlete)
        case .connectAI: sheet = .connectAI
        }
    }

    func open(_ route: ProposalsRoute) {
        switch route {
        case .edit(let id): sheet = .editProposal(id)
        }
    }

    /// Opens what onboarding's last step picked: the builder or Ask your AI.
    private func openHandoff() {
        guard let handoff else { return }
        self.handoff = nil
        switch handoff {
        case .buildForMe, .buildProgram:
            selection = .programs
            programStart = handoff == .buildForMe ? .forMe : .build
        case .askAI:
            selection = .programs
            programStart = .ask
        case .home:
            break
        }
    }
}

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
        } else if screen == "checkin" {
            Task { await openLatestCheckIn() }
        } else if screen == "connect" {
            sheet = .connectAI
        } else if screen == "review", let draft = try? context.fetch(ProgramQuery.pendingProposals()).first {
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
