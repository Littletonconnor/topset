import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The You tab, grouped as in iOS Settings: the profile, training, AI and
/// Health connections, the app's own behaviour, your data and the account.
/// Every change saves as it is made.
public struct SettingsScreen: View {
    private let version: String
    private let syncStatus: SyncService.Status
    private let syncedAt: Date?
    private let trouble: OutboxEntry.Failure?
    private let permissions: SystemPermissions
    /// Deletes on the server; nil in previews, where there is nothing to send.
    private let sync: SyncService?
    private let onRoute: (SettingsRoute) -> Void

    @Environment(\.modelContext) private var context
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @Query(BodyQuery.entries()) private var bodyRows: [BodyMetric]
    @State private var path: [SettingsPage] = []

    /// - Parameters:
    ///   - version: the marketing version and build, such as "1.0 (1)".
    ///   - syncStatus: how sync is going, from the app's `SyncService`.
    ///   - syncedAt: when sync last left nothing waiting.
    ///   - permissions: the iOS prompts Notifications and Apple Health lead to.
    ///   - onRoute: opens screens another feature owns.
    public init(
        version: String,
        sync: SyncService,
        permissions: SystemPermissions,
        onRoute: @escaping (SettingsRoute) -> Void
    ) {
        self.version = version
        self.syncStatus = sync.status
        self.syncedAt = sync.syncedAt
        self.trouble = sync.trouble
        self.permissions = permissions
        self.sync = sync
        self.onRoute = onRoute
    }

    /// The same, with sync's state given directly, for previews.
    public init(
        version: String,
        syncStatus: SyncService.Status,
        syncedAt: Date? = nil,
        permissions: SystemPermissions,
        onRoute: @escaping (SettingsRoute) -> Void
    ) {
        self.version = version
        self.syncStatus = syncStatus
        self.syncedAt = syncedAt
        self.trouble = nil
        self.permissions = permissions
        self.sync = nil
        self.onRoute = onRoute
    }

    public var body: some View {
        NavigationStack(path: $path) {
            Form {
                if let athlete = athletes.first {
                    rows(athlete)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("You")
            // This tab has no buttons in the bar, so a title under it leaves the bar an empty gap.
            .toolbarTitleDisplayMode(.inlineLarge)
            .navigationDestination(for: SettingsPage.self) { page in
                if let athlete = athletes.first { destination(page, athlete: athlete) }
            }
        }
        .onAppear {
            // Debug builds launched with -TopsetScreen settings-<page> open that page.
            if path.isEmpty, let page = ScreenTour.page(in: "settings").flatMap(SettingsPage.init(tour:)) {
                path = [page]
            }
        }
    }

    @ViewBuilder
    private func rows(_ athlete: Athlete) -> some View {
        Section {
            NavigationLink(value: SettingsPage.profile) { ProfileHeader(athlete: athlete) }
                .listRowBackground(ProfileHeaderLand(goal: athlete.goal))
                .listRowSeparator(.hidden)
                .navigationLinkIndicatorVisibility(.hidden)
            NavigationLink(value: SettingsPage.body) {
                SettingsLabel(
                    "Body", verbatimDetail: Self.bodySummary(bodyRows), symbol: "scalemass")
            }
            FriendsRow { onRoute(.friends) }
        }
        Section(label: "Training") {
            row(.units, "Units and equipment", detail: Self.unitsSummary(athlete), symbol: "ruler")
            row(.training, "Training", detail: Self.trainingSummary(athlete.preferences), symbol: "dumbbell")
        }
        Section(label: "Connections") {
            row(.connections, "AI connections", detail: Self.connectionsSummary(connections), symbol: "sparkles")
            row(.health, "Apple Health", detail: "Workouts, body weight and recovery", symbol: "heart")
            row(.runSources, "Runs from your apps", detail: "Strava, Garmin, Apple Watch", symbol: "figure.run")
        }
        Section(label: "App") {
            row(.notifications, "Notifications", detail: notificationsSummary(athlete.preferences), symbol: "bell")
            row(
                .sounds, "Sounds and haptics", detail: Self.soundsSummary(athlete.preferences),
                symbol: "speaker.wave.2")
            row(
                .appearance, "Appearance",
                detail: (athlete.preferences?.appearance ?? .system).title,
                symbol: "circle.lefthalf.filled")
        }
        Section(label: "Data") {
            row(
                .data, "Your data", detail: Self.text(for: syncStatus, syncedAt: syncedAt, trouble: trouble),
                symbol: "externaldrive")
        }
        Section {
            row(.guide, "Guide", detail: "How to use Topset", symbol: "book")
        }
        Section {
            NavigationLink(value: SettingsPage.account) {
                SettingsLabel("Account", verbatimDetail: Self.accountSummary(athlete), symbol: "person.crop.circle")
                    .photoIcon()
            }
            row(.feedback, "Send feedback", detail: "What works, what doesn't", symbol: "bubble.left")
            row(.about, "About Topset", detail: "Version \(version)", symbol: "info.circle")
        }
    }

    @ViewBuilder
    private func destination(_ page: SettingsPage, athlete: Athlete) -> some View {
        switch page {
        case .profile: ProfileScreen(athlete: athlete)
        case .units: UnitsScreen(athlete: athlete)
        case .training: TrainingScreen(athlete: athlete, preferences: preferences(of: athlete))
        case .connections:
            ConnectionsScreen { onRoute(.connect($0)) }
        case .connection(let id):
            ConnectionLookup(id: id) { onRoute(.changeLog) }
        case .body, .measurement, .photos: BodyPages(page: page, permissions: permissions)
        case .health: HealthScreen(permissions: permissions)
        case .runSources: RunSourcesScreen(permissions: permissions)
        case .notifications:
            NotificationsScreen(preferences: preferences(of: athlete), permissions: permissions)
        case .sounds: SoundsScreen(preferences: preferences(of: athlete))
        case .appearance: AppearanceScreen(preferences: preferences(of: athlete))
        case .data:
            DataScreen(
                syncDetail: Self.text(for: syncStatus, syncedAt: syncedAt, trouble: trouble),
                onImport: { onRoute(.importHistory) }, onDeleteAll: { await delete(.deleteAllData) })
        case .sync:
            SyncScreen(status: syncStatus, syncedAt: syncedAt, sync: sync)
        case .guide, .topic: guidePage(page, countsRepsLeft: athlete.experience == .new)
        case .account:
            accountScreen(athlete)
        case .feedback: FeedbackScreen(version: version)
        case .about: AboutScreen(athlete: athlete, version: version)
        }
    }

    /// The athlete's saved preferences, made and attached if an older record has none,
    /// so a switch never edits a copy that is thrown away.
    private func preferences(of athlete: Athlete) -> Preferences {
        Profile(context: context).preferences(of: athlete)
    }

    private func notificationsSummary(_ preferences: Preferences?) -> String {
        guard let preferences else { return "" }
        return Self.notificationsSummary(
            drafts: preferences.notifyAIDrafts,
            reminders: preferences.notifyReminder && preferences.reminderMinutes != nil,
            weekly: preferences.notifyWeeklySummary)
    }
}

/// A plain row and the guide, then signing out and deleting, which leave You for another feature.
extension SettingsScreen {
    private func row(_ page: SettingsPage, _ title: LocalizedStringKey, detail: String, symbol: String) -> some View {
        NavigationLink(value: page) { SettingsLabel(title, verbatimDetail: detail, symbol: symbol) }
    }

    @ViewBuilder
    private func guidePage(_ page: SettingsPage, countsRepsLeft: Bool) -> some View {
        if case .topic(let id) = page {
            if let topic = GuideTopic.find(id, countsRepsLeft: countsRepsLeft) { GuideTopicScreen(topic: topic) }
        } else {
            GuideScreen(countsRepsLeft: countsRepsLeft) { onRoute(.practice) }
        }
    }

    private func accountScreen(_ athlete: Athlete) -> some View {
        AccountScreen(
            athlete: athlete, syncStatus: syncStatus,
            onSignIn: { onRoute(.signIn) },
            onCheckSignOut: { await sync?.checkBeforeSignOut() ?? .init(unsent: 0, hasAccount: false) },
            onSignOut: {
                path = []
                onRoute(.signOut)
            },
            onDelete: {
                // Signed in with Apple: Apple's sheet gives the code that ends its grant.
                let appleCode = athlete.signIn == .apple ? await AppleReauthorization.code() : nil
                return await delete(.deleteAccount, appleCode: appleCode)
            },
            onPhotoChange: { sync?.schedule() })
    }

    /// Deletes the server's copy first, then asks `AppFeature` to delete this
    /// phone's, so a failure leaves everything where it was. Nil when done.
    private func delete(_ route: SettingsRoute, appleCode: String? = nil) async -> SyncService.DeleteFailure? {
        if let sync {
            let failure =
                route == .deleteAccount ? await sync.deleteAccount(appleCode: appleCode) : await sync.deleteAllData()
            if let failure { return failure }
        }
        path = []
        onRoute(route)
        return nil
    }
}

/// The first row: an initial, the name, and the goal with training days.
#Preview {
    SettingsScreen(version: "1.0 (1)", syncStatus: .waitingForAccount, permissions: .none) { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
