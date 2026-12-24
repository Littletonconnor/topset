import Activities
import Contracts
import DesignSystem
import Friends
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
    /// The tracked run or walk, on screen or put away above the tab bar.
    let runs: RunKeeper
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
    @State var programStart: ProgramStart?
    /// The week Programs opens the running program on, from Today or a notification.
    @State var programWeek: Int?
    /// Pick a new program was chosen under What's next?: it opens once that sheet closes.
    @State var programAfterSheet: ProgramStart?
    /// Ask your AI in the workout found no AI: Connect your AI opens once the workout closes.
    @State var connectAfterWorkout = false
    /// The Today card the open sheet or workout zoomed out of; fixed until it closes.
    @State var zoomSource: String?
    /// Keeps Topset running with the phone locked, so the Live Activity can sound the end of a rest.
    @State var liveSession = LiveWorkoutSession()
    @State var runShown = false
    /// The guide's practice pages, from Today or You.
    @State var practice: PracticeStart?
    /// The run on the Lock Screen was tapped with something open: it opens once that closes.
    @State var runNext = false
    /// One waiting for the start sheet to close.
    @State var runAfterSheet: RunStart?
    /// Whether Health's sheet comes before that run, read while the start sheet is open.
    @State var runHealth: RunHealthGate?
    /// Add a past run was tapped: Log a run opens once the start sheet closes.
    @State var pastRunNext = false
    /// Start workout was asked for over a sheet: the workout opens once the sheet closes.
    @State var workoutAfterSheet = false
    @Namespace private var zoom
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    private var friendsSection: FriendsHomeSection {
        FriendsHomeSection(
            sync: sync, onSignIn: { sheet = .signIn }, onTrackRun: { open(ProgramsRoute.trackRun) })
    }

    var body: some View {
        TabView(selection: $selection) {
            Tab(value: AppTab.home) {
                HomeScreen(
                    restoredSoFar: sync.restoredSoFar,
                    friends: { AnyView(friendsSection) },
                    waitingFriends: { AnyView(FriendsWaitingSection(sync: sync)) },
                    onRoute: { openFromHome($0) }
                )
                .pageWidth()
            } label: {
                AppTab.home.label
            }
            Tab(value: AppTab.programs) {
                ProgramsScreen(newProgram: $programStart, openWeek: $programWeek, onRoute: open)
                    .pageWidth()
            } label: {
                AppTab.programs.label
            }
            Tab(value: AppTab.history) {
                HistoryScreen(
                    onStart: { open(HomeRoute.startWorkout) }, onImport: { sheet = .importHistory },
                    bottomTaken: accessoryBar.isShown,
                    onAgain: startAgain,
                    links: PastWorkoutLinks(
                        share: { AnyView(ShareSheet(moments: [$0])) }, edit: { AnyView(EditSetsScreen(workout: $0)) }),
                    recap: { AnyView(RecapScreen(period: $0)) }
                )
                .pageWidth()
            } label: {
                AppTab.history.label
            }
            Tab(value: AppTab.you) {
                SettingsScreen(version: version, sync: sync, permissions: permissions, onRoute: open)
                    .pageWidth()
            } label: {
                AppTab.you.label
            }
        }
        // The bar shrinks while you scroll down, as in Music and Fitness; the workout accessory goes inline beside it.
        // History's search comes up beside it (`LiftSearch`).
        .tabBarMinimizeBehavior(.onScrollDown)
        .modifier(accessoryBar)
        .sheet(item: $sheet, onDismiss: afterSheet) { content(for: $0).zoomFrom(zoomSource) }
        .modifier(LiveRunCover(runs: runs, shown: $runShown))
        .modifier(PracticeCover(athlete: athlete, start: $practice))
        .fullScreenCover(item: $workout, onDismiss: afterWorkoutCover) { workout in
            WorkoutFlow(workout: workout, athlete: athlete, links: workoutLinks, permissions: permissions) { close() }
                .pageWidth()
                .zoomFrom(zoomSource)
                .onAppear { PerfProbe.mark("resume_workout") }
        }
        .environment(\.zoomNamespace, zoom)
        .onAppear {
            PerfProbe.mark("home_ready")
            var watch = Stopwatch()
            // A workout left running when the app was closed opens again.
            workout = WorkoutLog(context: context).activeWorkout()
            if workout == nil { WorkoutActivity.end() }
            let resumeMs = watch.lap()
            if workout != nil {
                Diagnostics.timing("workout resumed", area: "workout", Wait(ms: resumeMs, budget: Budget.openWorkout))
            }
            sync.schedule()
            openHandoff()
            WidgetRefresh.start(in: context)
            openTour()
            // Runs with the first frame; both hangs seen on a phone came within a second or two of it.
            Diagnostics.note(
                "tabs opened", area: "launch",
                ["resume_ms": .double(resumeMs), "total_ms": .double(watch.total)])
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                WorkoutActivity.clearRestOver()
                runs.reopen()
                // After the first frame: it reads the database, and launch must not wait for it.
                Task { await catchUpProgram() }
                Task { await openSharedImport() }
                Task { await refreshHealth() }
            case .background:
                WidgetRefresh.start(in: context)
                // Never at launch: reminders only need to be right once the app is out of sight.
                WorkoutReminders.update(in: context)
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
        // At once too: Start workout can set it before the tabs are on screen.
        .onChange(of: notifications?.link, initial: true) {
            guard let link = notifications?.link else { return }
            notifications?.link = nil
            open(link)
        }
        .onChange(of: workout?.id) {
            if workout != nil { minimized = nil }
            openPendingImport()
        }
        .onChange(of: sheet) { openPendingImport() }
        .onChange(of: runs.cameBack, initial: true) { openReturnedRun() }
        .onChange(of: liveSessionKey, initial: true) { followLiveSession() }
        .onDisappear { liveSession.end() }
        .diagnosticsTrail(tab: selection, sheet: sheet, workoutOpen: workout != nil)
    }

    private var accessoryBar: WorkoutAccessoryBar {
        WorkoutAccessoryBar(
            workout: minimized, athlete: athlete, run: runs.current, runShown: runShown, onOpen: { reopen() },
            onOpenRun: { runShown = true })
    }
}
