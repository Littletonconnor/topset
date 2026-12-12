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
    private let permissions: SystemPermissions
    private let onRoute: (SettingsRoute) -> Void

    @Environment(\.modelContext) private var context
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }, sort: \AIConnection.connectedAt)
    private var connections: [AIConnection]
    @State private var path: [SettingsPage] = []

    /// - Parameters:
    ///   - version: the marketing version and build, such as "1.0 (1)".
    ///   - syncStatus: how sync is going, from the app's `SyncService`.
    ///   - permissions: the iOS prompts Notifications and Apple Health lead to.
    ///   - onRoute: opens screens another feature owns.
    public init(
        version: String,
        syncStatus: SyncService.Status,
        permissions: SystemPermissions,
        onRoute: @escaping (SettingsRoute) -> Void
    ) {
        self.version = version
        self.syncStatus = syncStatus
        self.permissions = permissions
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
            .navigationDestination(for: SettingsPage.self) { page in
                if let athlete = athletes.first { destination(page, athlete: athlete) }
            }
        }
        .onAppear {
            // Debug builds launched with -TopsetScreen settings-<page> open that page.
            if path.isEmpty, let page = ScreenTour.page(in: "settings").flatMap(SettingsPage.init(rawValue:)) {
                path = [page]
            }
        }
    }

    @ViewBuilder
    private func rows(_ athlete: Athlete) -> some View {
        Section {
            NavigationLink(value: SettingsPage.profile) { ProfileHeader(athlete: athlete) }
        }
        Section(label: "Training") {
            row(.units, "Units and equipment", detail: Self.unitsSummary(athlete), symbol: "scalemass")
            row(.training, "Training", detail: Self.trainingSummary(athlete.preferences), symbol: "dumbbell")
        }
        Section(label: "Connections") {
            row(.connections, "AI connections", detail: Self.connectionsSummary(connections), symbol: "sparkles")
            row(.health, "Apple Health", detail: "Workouts, bodyweight and recovery", symbol: "heart")
        }
        Section(label: "App") {
            row(.notifications, "Notifications", detail: notificationsSummary(athlete.preferences), symbol: "bell")
            row(
                .appearance, "Appearance",
                detail: (athlete.preferences?.appearance ?? .dark).title,
                symbol: "circle.lefthalf.filled")
        }
        Section(label: "Data") {
            row(.data, "Your data", detail: Self.text(for: syncStatus), symbol: "externaldrive")
        }
        Section {
            row(.account, "Account", detail: Self.accountSummary(athlete), symbol: "person.crop.circle")
            row(.about, "About Topset", detail: "Version \(version)", symbol: "info.circle")
        }
    }

    private func row(_ page: SettingsPage, _ title: LocalizedStringKey, detail: String, symbol: String) -> some View {
        NavigationLink(value: page) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(Palette.ink)
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            } icon: {
                Image(systemName: symbol).foregroundStyle(Palette.accentText)
            }
        }
    }

    @ViewBuilder
    private func destination(_ page: SettingsPage, athlete: Athlete) -> some View {
        switch page {
        case .profile: ProfileScreen(athlete: athlete)
        case .units: UnitsScreen(athlete: athlete)
        case .training: TrainingScreen(preferences: preferences(of: athlete))
        case .connections: ConnectionsScreen { onRoute(.connectAI) }
        case .health: HealthScreen(permissions: permissions)
        case .notifications:
            NotificationsScreen(athlete: athlete, preferences: preferences(of: athlete), permissions: permissions)
        case .appearance: AppearanceScreen(preferences: preferences(of: athlete))
        case .data:
            DataScreen(syncStatus: syncStatus) {
                onRoute(.changeLog)
            } onImport: {
                onRoute(.importHistory)
            }
        case .account: AccountScreen(athlete: athlete, syncStatus: syncStatus) { onRoute(.deleteAccount) }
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
        let on = [
            preferences.notifyRestDone ? String(localized: "Rest done") : nil,
            preferences.notifyReminder && preferences.reminderMinutes != nil ? String(localized: "Reminders") : nil,
        ].compactMap { $0 }
        return on.isEmpty ? String(localized: "Off") : on.formatted(.list(type: .and))
    }

    static func text(for status: SyncService.Status) -> String {
        switch status {
        case .waitingForAccount: String(localized: "On this phone only")
        case .upToDate: String(localized: "Up to date")
        case .pending(let count): String(localized: "\(count) changes waiting")
        case .needsSignIn: String(localized: "Sign in again")
        }
    }

    /// "Muscle · 4 days a week".
    static func profileSummary(goal: Goal, days: Int) -> String {
        guard days > 0 else { return goal.title }
        return "\(goal.title) · \(days) day\(days == 1 ? "" : "s") a week"
    }

    /// "Pounds · 45 lb bar · 2 gyms".
    static func unitsSummary(_ athlete: Athlete) -> String {
        var parts = ["Pounds"]
        if let gym = athlete.defaultGym { parts.append("\(poundsText(gym.barLb)) lb bar") }
        if athlete.gyms.count > 1 { parts.append("\(athlete.gyms.count) gyms") }
        return parts.joined(separator: " · ")
    }

    /// "Double progression · RPE on working sets".
    static func trainingSummary(_ preferences: Preferences?) -> String {
        let progression = (preferences?.progression ?? .double).title
        let rpe: String =
            switch preferences?.rpePrompt ?? .working {
            case .never: "no RPE"
            case .working: "RPE on working sets"
            case .every: "RPE on every set"
            }
        return "\(progression) · \(rpe)"
    }

    /// "Claude and ChatGPT", or "None yet".
    static func connectionsSummary(_ connections: [AIConnection]) -> String {
        connections.isEmpty
            ? String(localized: "None yet") : connections.map(\.displayName).formatted(.list(type: .and))
    }

    static func accountSummary(_ athlete: Athlete) -> String {
        switch athlete.signIn {
        case .apple: String(localized: "Signed in with Apple")
        case .email: athlete.email ?? String(localized: "Signed in with email")
        }
    }
}

/// The screens pushed from You.
enum SettingsPage: String, Hashable {
    case profile
    case units
    case training
    case connections
    case health
    case notifications
    case appearance
    case data
    case account
    case about
}

/// The first row: an initial, the name, and the goal with training days.
private struct ProfileHeader: View {
    let athlete: Athlete

    var body: some View {
        HStack(spacing: Space.s3) {
            Text(verbatim: initial)
                .font(.topsetTitle2)
                .foregroundStyle(Palette.onAccent)
                .frame(width: 52, height: 52)
                .background(Palette.accent, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: athlete.displayName.isEmpty ? String(localized: "Your profile") : athlete.displayName)
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: SettingsScreen.profileSummary(goal: athlete.goal, days: athlete.trainingDays.count))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
        }
        .padding(.vertical, Space.s1)
    }

    private var initial: String {
        athlete.displayName.first.map { String($0).uppercased() } ?? "T"
    }
}

#Preview {
    SettingsScreen(version: "1.0 (1)", syncStatus: .waitingForAccount, permissions: .none) { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
