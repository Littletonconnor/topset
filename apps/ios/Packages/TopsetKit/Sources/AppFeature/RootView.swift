import Activities
import DesignSystem
import Health
import Logging
import Onboarding
import Store
import SwiftData
import SwiftUI
import UserNotifications

/// The app's root: onboarding until setup is finished, then the tabs. Setup
/// reopens on its unfinished step after a quit, and from About › Show the
/// welcome again.
public struct RootView: View {
    private let version: String
    private let sync: SyncService
    private let health: HealthService
    private let permissions: SystemPermissions
    private let signIn: any SignInService

    @Environment(\.modelContext) private var context
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    /// Where onboarding's last step asked to go, for the tabs to open.
    @State private var handoff: OnboardingResult?
    /// Set while the account is deleted, so no screen reads a deleted row.
    @State private var deleting = false

    /// - Parameters:
    ///   - version: shown in Settings, such as "1.0 (1)".
    ///   - sync: started by `AppScene`; screens only read its status.
    ///   - health: Apple Health, made by `AppScene`.
    ///   - signIn: the account service, made by `AppScene`.
    public init(version: String, sync: SyncService, health: HealthService, signIn: any SignInService) {
        self.version = version
        self.sync = sync
        self.health = health
        self.signIn = signIn
        permissions = .live(health: health)
    }

    public var body: some View {
        Group {
            if deleting {
                Palette.bg.ignoresSafeArea()
            } else if let athlete = athletes.first, athlete.setupStep == nil {
                AppTabs(
                    athlete: athlete,
                    version: version,
                    sync: sync,
                    health: health,
                    permissions: permissions,
                    handoff: $handoff,
                    onDeleteAccount: { deleteAccount() }
                )
                .transition(.opacity)
            } else {
                OnboardingFlow(resumeStep: athletes.first?.setupStep, signIn: signIn, permissions: permissions) {
                    handoff = $0
                }
                .transition(.opacity)
            }
        }
        .animation(.smooth, value: athletes.first?.setupStep == nil && !athletes.isEmpty)
        .preferredColorScheme((ScreenTour.appearance ?? athletes.first?.preferences?.appearance)?.colorScheme)
        .onAppear { PerfProbe.mark("first_frame") }
        // Volt as text fails contrast in light mode, so tinted controls use the
        // accent-text token, which darkens to olive there.
        .tint(Palette.accentText)
    }

    /// Closes the tabs without animation, then deletes everything, scheduled
    /// reminders, rest alerts, the Live Activity and the widgets' data
    /// included; Welcome opens.
    private func deleteAccount() {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) { deleting = true }
        let notifications = UNUserNotificationCenter.current()
        notifications.removeAllPendingNotificationRequests()
        notifications.removeAllDeliveredNotifications()
        WorkoutActivity.end()
        WidgetSnapshotStore.write(.empty)
        signIn.signOut()
        Task {
            await Task.yield()
            Profile(context: context).deleteEverything()
            deleting = false
        }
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
            signIn: OnDeviceSignIn()
        )
        .modelContainer(container)
        .preferredColorScheme(.dark)
    }
}
