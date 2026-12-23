import Activities
import DesignSystem
import Health
import Logging
import Onboarding
import Settings
import Store
import SwiftData
import SwiftUI
import Training
import UserNotifications

/// The app's root: onboarding until setup is finished, the guide once, then the tabs. Setup
/// reopens on its unfinished step after a quit, and from About › Show the
/// welcome again.
struct RootView: View {
    private let version: String
    private let sync: SyncService
    private let health: HealthService
    private let runs: RunKeeper
    private let permissions: SystemPermissions
    private let signIn: any SignInService

    @Environment(\.modelContext) var context
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    /// Where onboarding's last step asked to go, for the tabs to open.
    @State var handoff: OnboardingResult?
    /// Set while the account or all data is deleted, so no screen reads a deleted row.
    @State private var deleting = false
    /// The guide's page, from the end of setup until it is finished or skipped.
    @State var guidePage = GuidePage.reopened
    /// The guide's last card, over the real Today.
    @State var todayGuide: Practice?

    /// - Parameters:
    ///   - version: shown in Settings, such as "1.0 (1)".
    ///   - sync: started by `AppScene`; screens only read its status.
    ///   - health: Apple Health, made by `AppScene`.
    ///   - runs: the run or walk under way, made by `AppScene`.
    ///   - signIn: the account service, made by `AppScene`.
    init(
        version: String, sync: SyncService, health: HealthService, runs: RunKeeper, signIn: any SignInService
    ) {
        self.version = version
        self.sync = sync
        self.health = health
        self.runs = runs
        self.signIn = signIn
        permissions = .live(health: health)
    }

    var body: some View {
        Group {
            if deleting {
                Palette.bg.ignoresSafeArea()
            } else if let athlete = athletes.first, athlete.setupStep == nil, let guidePage, guidePage != .today {
                GuideFlow(athlete: athlete, start: guidePage, onTurn: turnGuide, onLeave: endGuide)
                    .motionTransition(.fade)
            } else if let athlete = athletes.first, athlete.setupStep == nil {
                AppTabs(
                    athlete: athlete,
                    version: version,
                    sync: sync,
                    health: health,
                    runs: runs,
                    permissions: permissions,
                    signIn: signIn,
                    handoff: $handoff,
                    guide: todayGuide,
                    onLeave: { leave($0) }
                )
                .motionTransition(.fade)
            } else {
                OnboardingFlow(resumeStep: athletes.first?.setupStep, signIn: signIn, permissions: permissions) {
                    finishSetup($0)
                }
                .pageWidth()
                .motionTransition(.fade)
            }
        }
        .motion(.enter, value: athletes.first?.setupStep == nil && !athletes.isEmpty)
        .motion(.enter, value: guidePage == nil || guidePage == .today)
        .preferredColorScheme((ScreenTour.appearance ?? athletes.first?.preferences?.appearance)?.colorScheme)
        // Every haptic and sound reads You › Sounds and haptics from here.
        .environment(\.cueSettings, CueSettings(athletes.first?.preferences))
        // Every avatar, the lifter's and their friends', reads its photo from here.
        .profilePhoto()
        .friendPhotos()
        .onAppear {
            PerfProbe.mark("first_frame")
            if guidePage == .today { showTodayGuide() }
        }
        // Every load on screen reads the lifter's unit from here.
        .onChange(of: athletes.first?.preferences?.units, initial: true) { _, unit in
            WeightUnitSetting.shared.unit = unit ?? .pounds
        }
        // System blue as text is under 4.5:1 in light mode, so tinted controls use
        // the accent-text token, which deepens there.
        .tint(Palette.accentText)
    }

    private func leave(_ route: SettingsRoute) {
        switch route {
        case .deleteAccount: deleteAccount()
        case .deleteAllData: deleteAllData()
        case .signOut: signOut()
        case .connectAI, .connect, .signIn, .importHistory, .changeLog, .friends, .practice: break
        }
    }

    /// Closes the tabs without animation, then deletes everything, scheduled
    /// reminders, rest alerts, the Live Activity, the widgets' data,
    /// progress photos and the profile photo included; Welcome opens.
    private func deleteAccount() {
        signIn.signOut()
        closeTabs { deleteThisPhonesCopy() }
    }

    /// Closes the tabs, stops sync so no pass writes to a row about to go,
    /// ends the session, and deletes this phone's copy as deleting the
    /// account does; Welcome opens for the next sign-in. What synced stays
    /// in the account.
    private func signOut() {
        closeTabs {
            await sync.stop()
            signIn.signOut()
            deleteThisPhonesCopy()
        }
    }

    private func deleteThisPhonesCopy() {
        Profile(context: context).deleteEverything()
        ProgressPhotos().deleteAll()
        ProfilePhoto.shared.remove()
        GuideProgress().forget()
        guidePage = nil
        todayGuide = nil
    }

    /// Closes the tabs, deletes every workout, program and report on this
    /// phone with the Live Activity, rest alerts and widgets' data, and opens
    /// the tabs again on an empty Home. The account and settings stay.
    private func deleteAllData() {
        closeTabs { Profile(context: context).deleteTrainingData() }
    }

    /// Takes the tabs down without animation, so no screen holds a row about
    /// to go, clears what iOS shows outside the app, then runs `delete`.
    private func closeTabs(then delete: @escaping @MainActor () async -> Void) {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) { deleting = true }
        let notifications = UNUserNotificationCenter.current()
        notifications.removeAllPendingNotificationRequests()
        WorkoutReminders.forget()
        notifications.removeAllDeliveredNotifications()
        WorkoutActivity.end()
        runs.discard()
        WidgetSnapshotStore.write(.empty)
        Task {
            await Task.yield()
            await delete()
            deleting = false
        }
    }
}

extension CueSettings {
    /// The lifter's Haptics and Sounds, or the defaults before setup.
    fileprivate init(_ preferences: Preferences?) {
        guard let preferences else {
            self = .standard
            return
        }
        self.init(haptics: Haptics(rawValue: preferences.haptics.rawValue) ?? .full, sounds: preferences.sounds)
    }
}

extension Preferences.Appearance {
    /// What `preferredColorScheme` takes: nil follows iOS.
    fileprivate var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

#Preview("Dark") {
    if let container = try? TopsetStore.makeContainer(inMemory: true) {
        RootView(
            version: "1.0 (1)", sync: SyncService(container: container), health: HealthService(container: container),
            runs: RunKeeper(container: container),
            signIn: OnDeviceSignIn()
        )
        .modelContainer(container)
        .preferredColorScheme(.dark)
    }
}
