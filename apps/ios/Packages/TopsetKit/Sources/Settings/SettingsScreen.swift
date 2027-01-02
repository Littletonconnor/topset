import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The You tab: the lifter and their goal on a full-width sky, then what can be set, grouped as in iOS Settings:
/// body and friends, training, AI and Health connections, the app's own behaviour, and the account.
/// Every change saves as it is made.
public struct SettingsScreen: View {
    private let version: String
    private let syncStatus: SyncService.Status
    private let syncedAt: Date?
    private let trouble: OutboxEntry.Failure?
    private let permissions: SystemPermissions
    /// Deletes on the server; nil in previews, where there is nothing to send.
    private let sync: SyncService?
    /// Find people, which Friends draws.
    private let findPeople: () -> AnyView
    private let onRoute: (SettingsRoute) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @Query(BodyQuery.latest(.bodyweightLb)) private var weight: [BodyMetric]
    @Query(BodyQuery.latest(.waistIn)) private var waist: [BodyMetric]
    @State private var path: [SettingsPage] = []

    /// - Parameters:
    ///   - version: the marketing version and build, such as "1.0 (1)".
    ///   - syncStatus: how sync is going, from the app's `SyncService`.
    ///   - syncedAt: when sync last left nothing waiting.
    ///   - permissions: the iOS prompts Notifications and Apple Health lead to.
    ///   - findPeople: the page Friends draws for Find people.
    ///   - onRoute: opens screens another feature owns.
    public init(
        version: String,
        sync: SyncService,
        permissions: SystemPermissions,
        findPeople: @escaping () -> AnyView = { AnyView(EmptyView()) },
        onRoute: @escaping (SettingsRoute) -> Void
    ) {
        self.version = version
        self.findPeople = findPeople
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
        self.findPeople = { AnyView(EmptyView()) }
        self.syncedAt = syncedAt
        self.trouble = nil
        self.permissions = permissions
        self.sync = nil
        self.onRoute = onRoute
    }

    public var body: some View {
        NavigationStack(path: $path) {
            let light = TrailLight(at: skyTime ?? .now)
            SkyPage(title: String(localized: "You"), light: light) { place in
                if let athlete = athletes.first { ProfileHeader(athlete: athlete, place: place, light: light) }
            } rest: {
                if let athlete = athletes.first { rows(athlete) }
            }
            .navigationDestination(for: SettingsPage.self) { page in
                if let athlete = athletes.first { destination(page, athlete: athlete).timed(as: .settings) }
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
        YouRows {
            row(.body, "Body", value: Self.bodyValue(weight + waist), symbol: "scalemass")
            FriendsRow { onRoute(.friends) }
            FindPeopleRow()
        }
        YouRows {
            row(.gym, "My gym", symbol: "ruler")
            row(.training, "Weights, rest and effort", symbol: "dumbbell")
        }
        YouRows {
            row(.connections, "AI connections", value: Self.connectionsValue(connections), symbol: "sparkles")
            row(.health, "Health and wearables", symbol: "applewatch")
        }
        YouRows {
            row(
                .notifications, "Notifications", value: Self.notificationsValue(athlete.preferences), symbol: "bell")
            row(.sounds, "Sounds and haptics", symbol: "speaker.wave.2")
            row(
                .appearance, "Appearance", value: (athlete.preferences?.appearance ?? .system).title,
                symbol: "circle.lefthalf.filled")
        }
        YouRows {
            row(.account, "Account", value: Self.accountValue(athlete), symbol: "person.crop.circle")
            PlanRow()
            NavigationLink(value: SettingsPage.data) {
                YouRow(
                    "Your data", value: Self.syncValue(syncStatus, trouble: trouble), symbol: "externaldrive",
                    needsYou: true)
            }
            row(.guide, "Guide", symbol: "book")
            row(.feedback, "Send feedback", symbol: "bubble.left")
            row(.about, "About Topset", symbol: "info.circle")
        }
    }

    @ViewBuilder
    private func destination(_ page: SettingsPage, athlete: Athlete) -> some View {
        switch page {
        case .profile: ProfileScreen(athlete: athlete)
        case .people: findPeople()
        case .gym: GymScreen(gym: Profile(context: context).defaultGym(of: athlete), athlete: athlete)
        case .training: TrainingScreen(athlete: athlete, preferences: preferences(of: athlete))
        case .connections:
            ConnectionsScreen { onRoute(.connect($0)) }
        case .connection(let id):
            ConnectionLookup(id: id) { onRoute(.changeLog) }
        case .body, .measurement: BodyPages(page: page, permissions: permissions)
        case .health: HealthScreen(permissions: permissions)
        case .notifications:
            NotificationsScreen(preferences: preferences(of: athlete), permissions: permissions)
        case .sounds: SoundsScreen(preferences: preferences(of: athlete))
        case .appearance: AppearanceScreen(preferences: preferences(of: athlete))
        case .data:
            DataScreen(
                syncDetail: Self.text(for: syncStatus, syncedAt: syncedAt, trouble: trouble),
                syncFooter: Self.syncFooter(for: syncStatus), onImport: { onRoute(.importHistory) },
                onDeleteAll: { await deleteAllData() })
        case .sync:
            SyncScreen(status: syncStatus, syncedAt: syncedAt, sync: sync) { onRoute(.signIn) }
        case .guide, .topic: guidePage(page, effort: athlete.effort)
        case .account:
            AccountPage(athlete: athlete, needsSignIn: syncStatus == .needsSignIn, sync: sync) { route in
                if route != .signIn { path = [] }
                onRoute(route)
            }
        case .plan: PlanScreen(athlete: athlete)
        case .feedback: FeedbackScreen(version: version)
        case .about: AboutScreen(version: version)
        }
    }

    /// The athlete's saved preferences, made and attached if an older record has none,
    /// so a switch never edits a copy that is thrown away.
    private func preferences(of athlete: Athlete) -> Preferences {
        Profile(context: context).preferences(of: athlete)
    }
}

/// A plain row and the guide, then deleting, which leaves You for another feature.
extension SettingsScreen {
    private func row(_ page: SettingsPage, _ title: LocalizedStringKey, value: String? = nil, symbol: String)
        -> some View
    {
        NavigationLink(value: page) { YouRow(title, value: value, symbol: symbol) }
    }

    @ViewBuilder
    private func guidePage(_ page: SettingsPage, effort: EffortScale?) -> some View {
        if case .topic(let id) = page {
            if let topic = GuideTopic.find(id, effort: effort) { GuideTopicScreen(topic: topic) }
        } else {
            GuideScreen(effort: effort) { onRoute(.practice) }
        }
    }

    /// Deletes the server's copy first, then asks `AppFeature` to delete this
    /// phone's, so a failure leaves everything where it was. Nil when done.
    private func deleteAllData() async -> SyncService.DeleteFailure? {
        if let failure = await sync?.deleteAllData() { return failure }
        path = []
        onRoute(.deleteAllData)
        return nil
    }
}

#Preview {
    SettingsScreen(version: "1.0 (1)", syncStatus: .waitingForAccount, permissions: .none) { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
