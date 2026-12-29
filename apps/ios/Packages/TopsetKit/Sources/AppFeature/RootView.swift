import Activities
import DesignSystem
import Health
import Home
import Logging
import Onboarding
import Programs
import Settings
import Store
import SwiftData
import SwiftUI
import Training
import UserNotifications

/// The app's root: Welcome until there is a lifter on this phone, then the
/// tabs. Signing in, or starting without an account, is all it takes.
struct RootView: View {
    private let version: String
    private let sync: SyncService
    private let health: HealthService
    private let runs: RunKeeper
    private let membership: MembershipService
    private let permissions: SystemPermissions
    private let signIn: any SignInService

    @Environment(\.modelContext) private var context
    /// A friend's link kept until there is a lifter to open it for.
    @AppStorage(InviteLink.key) private var invite: String?
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    /// Set while the account or all data is deleted, so no screen reads a deleted row.
    @State private var deleting = false

    /// - Parameters:
    ///   - version: shown in Settings, such as "1.0 (1)".
    ///   - sync: started by `AppScene`; screens only read its status.
    ///   - health: Apple Health, made by `AppScene`.
    ///   - runs: the run or walk under way, made by `AppScene`.
    ///   - membership: the free week and paying, made by `AppScene`.
    ///   - signIn: the account service, made by `AppScene`.
    init(
        version: String, sync: SyncService, health: HealthService, runs: RunKeeper, membership: MembershipService,
        signIn: any SignInService
    ) {
        self.version = version
        self.sync = sync
        self.health = health
        self.runs = runs
        self.membership = membership
        self.signIn = signIn
        permissions = .live(health: health)
    }

    var body: some View {
        Group {
            if deleting {
                Palette.bg.ignoresSafeArea()
            } else if let athlete = athletes.first {
                MembershipGate(
                    athlete: athlete, version: version, sync: sync, membership: membership, signIn: signIn,
                    isBusy: { runs.current != nil }, onLeave: { leave($0) }
                ) { tabs(athlete) }
                .motionTransition(.fade)
            } else {
                OnboardingFlow(signIn: signIn, hasInvite: invite != nil, onPaste: { InviteLink.keep(pasted: $0) })
                    .pageWidth()
                    .motionTransition(.fade)
                    // A friend's link brought them here: it opens once they are in.
                    .onOpenURL { InviteLink.keep($0) }
                    // Today comes minutes later, after setup: nobody waited for it to open.
                    .onAppear { LaunchWait.current.forget() }
            }
        }
        .motion(.enter, value: !athletes.isEmpty)
        .preferredColorScheme((ScreenTour.appearance ?? athletes.first?.preferences?.appearance)?.colorScheme)
        // Every haptic and sound reads You › Sounds and haptics from here.
        .environment(\.cueSettings, CueSettings(athletes.first?.preferences))
        // Every avatar, the lifter's and their friends', reads its photo from here.
        .profilePhoto()
        .friendPhotos()
        .friendNames()
        .onAppear { PerfProbe.mark("first_frame") }
        // Every load on screen reads the lifter's unit from here.
        .onChange(of: athletes.first?.preferences?.units, initial: true) { _, unit in
            WeightUnitSetting.shared.unit = unit ?? .pounds
        }
        // And every effort, RPE or the reps left.
        .onChange(of: athletes.first?.experience, initial: true) { _, experience in
            EffortScaleSetting.shared.scale = EffortScale(experience)
        }
        // And every planned rest and workout length.
        .onChange(of: athletes.first?.preferences?.rest, initial: true) { _, rest in
            RestSettingStore.shared.setting = rest ?? RestSetting()
        }
        // System blue as text is under 4.5:1 in light mode, so tinted controls use
        // the accent-text token, which deepens there.
        .tint(Palette.accentText)
    }

    private func tabs(_ athlete: Athlete) -> some View {
        AppTabs(
            athlete: athlete,
            version: version,
            sync: sync,
            health: health,
            runs: runs,
            permissions: permissions,
            signIn: signIn,
            onLeave: { leave($0) }
        )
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
    /// the profile photo and routes included; Welcome opens.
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
        ProfilePhoto.shared.remove()
        RunRouteFiles().removeAll()
        StepDaysFile().remove()
        sync.forgetKept()
        membership.forget()
    }

    /// Closes the tabs, deletes every workout, program and report on this
    /// phone with the Live Activity, rest alerts and widgets' data, and opens
    /// the tabs again on an empty Home. The account and settings stay.
    private func deleteAllData() {
        closeTabs {
            Profile(context: context).deleteTrainingData()
            RunRouteFiles().removeAll()
            sync.forgetKeptTraining()
        }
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
            membership: MembershipService(sync: SyncService(container: container)),
            signIn: OnDeviceSignIn()
        )
        .modelContainer(container)
        .preferredColorScheme(.dark)
    }
}
