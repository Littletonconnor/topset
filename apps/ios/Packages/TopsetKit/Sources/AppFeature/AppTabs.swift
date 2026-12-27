import Activities
import Contracts
import DesignSystem
import Friends
import Health
import History
import Logging
import Onboarding
import Programs
import Proposals
import Settings
import Store
import SwiftData
import SwiftUI
import Training

/// The floating Liquid Glass tab bar, one navigation stack per tab, and the
/// live workout over everything. Features ask to go somewhere by naming a
/// route; this view decides what that opens, so features never depend on
/// each other.
struct AppTabs: View {
    let athlete: Athlete
    let version: String
    let sync: SyncService
    let health: HealthService
    /// The tracked run, class or other cardio, on screen or put away above the tab bar.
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
    @Environment(WatchLink.self) private var watch: WatchLink?
    @State var selection: AppTab = .home
    @State var workout: Workout?
    /// The running workout while it's closed; it rides above the tab bar.
    @State var minimized: Workout?
    @State var sheet: AppSheet?
    /// A shared export that arrived while a sheet or the workout was open.
    @State var pendingImport: URL?
    /// Workouts that just came in from another app, for History to show with Undo.
    @State var added: HistoryImporter.Added?
    @State var programStart: ProgramStart?
    /// The week Programs opens the running program on, from Today or a notification.
    @State var programWeek: Int?
    /// Pick a new program was chosen under What's next?: it opens once that sheet closes.
    @State var programAfterSheet: ProgramStart?
    /// A day on Today was tapped: History opens its calendar on this month.
    @State var calendarAsked = false
    /// Asked for with the workout, a run or the practice pages on screen, where no sheet can open: it opens once they
    /// close. A tapped notification's, or Connect your AI when Ask your AI in the workout found none.
    @State var sheetAfterCover: AppSheet?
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
    /// Whether Health's sheet comes before that run, read while Train or the start sheet is open.
    @State var runHealth: RunHealthGate?
    /// Add past cardio was tapped: it opens once the start sheet closes.
    @State var pastCardioNext = false
    /// Start workout was asked for over a sheet: the workout opens once the sheet closes.
    @State var workoutAfterSheet = false
    /// The day and time the tabs show, held still between taps so a tap doesn't change what they read.
    @State var now = Date.now
    @Namespace private var zoom
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        TabView(selection: $selection) {
            Tab(value: AppTab.home) {
                homeTab.equatable()
            } label: {
                AppTab.home.label
            }
            Tab(value: AppTab.programs) {
                programsTab.equatable()
            } label: {
                AppTab.programs.label
            }
            Tab(value: AppTab.history) {
                historyTab.equatable()
            } label: {
                AppTab.history.label
            }
            Tab(value: AppTab.you) {
                youTab.equatable()
            } label: {
                AppTab.you.label
            }
        }
        // The bar shrinks while you scroll down, as in Music and Fitness; the workout accessory goes inline beside it.
        // History's search comes up beside it (`LiftSearch`).
        .tabBarMinimizeBehavior(.onScrollDown)
        .modifier(accessoryBar)
        .sheet(item: $sheet, onDismiss: afterSheet) { content(for: $0).zoomFrom(zoomSource) }
        .modifier(LiveRunCover(runs: runs, shown: $runShown, onDismiss: openSheetAfterCover))
        .modifier(PracticeCover(athlete: athlete, start: $practice, onDismiss: openSheetAfterCover))
        .fullScreenCover(item: $workout, onDismiss: afterWorkoutCover) { workout in
            WorkoutFlow(workout: workout, athlete: athlete, links: workoutLinks, permissions: permissions) { close() }
                .pageWidth()
                .zoomFrom(zoomSource)
                .onAppear { PerfProbe.mark("resume_workout") }
        }
        .environment(\.zoomNamespace, zoom)
        .environment(\.skyTime, now)
        .environment(\.addFriendsLink, addFriendsLink)
        .environment(\.systemPermissions, permissions)
        .environment(\.friendLiftLink, Self.friendLiftLink)
        .environment(\.recordedRoute, RecordedRoute { [health] in await health.route(of: $0) })
        .onAppear {
            PerfProbe.mark("home_ready")
            var watch = Stopwatch()
            // A workout left running when the app was closed opens again.
            workout = WorkoutLog(context: context).workoutToResume()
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
                closeForgotten()
                freshenNow()
                WorkoutActivity.clearRestOver()
                runs.reopen()
                // After the first frame: it reads the database, and launch must not wait for it.
                Task { await catchUpProgram() }
                Task { await bringInShared() }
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
        .task(id: selection) { await readRunHealth() }
        .task {
            // Open past midnight, the tabs turn to the new day.
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) { freshenNow() }
        }
        .onOpenURL { url in openURL(url) }
        // At once too: Start workout can set it before the tabs are on screen.
        .onChange(of: notifications?.link, initial: true) {
            guard let link = notifications?.link else { return }
            notifications?.link = nil
            open(link)
        }
        .onChange(of: workout?.id) {
            if workout != nil {
                minimized = nil
                WorkoutReminders.dropLater()
            } else {
                workoutClosed()
                freshenNow()
            }
            bringInPending()
        }
        .onChange(of: minimized?.status) { dropFinishedElsewhere() }
        .onChange(of: sheet) { bringInPending() }
        .onChange(of: runs.cameBack, initial: true) { openReturnedRun() }
        .onChange(of: liveSessionKey, initial: true) { followLiveSession() }
        .onChange(of: watch?.finishes) { putWorkoutAway() }
        .onDisappear { liveSession.end() }
        .diagnosticsTrail(tab: selection, sheet: sheet, workoutOpen: workout != nil)
    }

    private var addFriendsLink: AddFriendsLink {
        AddFriendsLink { AnyView(AddFriendsSheet(sync: sync) { sheet = .signIn }) }
    }

    var accessoryBar: WorkoutAccessoryBar {
        WorkoutAccessoryBar(
            workout: minimized, athlete: athlete, run: runs.current, runShown: runShown, onOpen: { reopen() },
            onOpenRun: { runShown = true })
    }
}
