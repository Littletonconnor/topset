import Activities
import Contracts
import DesignSystem
import Friends
import Health
import History
import Logging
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
        .readsHealth(through: health)
    }
}
