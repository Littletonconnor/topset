import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The You tab: the lifter's profile and training settings, grouped as in
/// iOS Settings. Every change saves as it is made.
public struct SettingsScreen: View {
    private let version: String
    private let syncStatus: SyncService.Status

    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]

    /// - Parameters:
    ///   - version: the marketing version and build, such as "1.0 (1)".
    ///   - syncStatus: how sync is going, from the app's `SyncService`.
    public init(version: String, syncStatus: SyncService.Status) {
        self.version = version
        self.syncStatus = syncStatus
    }

    public var body: some View {
        NavigationStack {
            Form {
                if let athlete = athletes.first {
                    ProfileSection(athlete: athlete)
                    TrainingSection(athlete: athlete)
                }
                Section {
                    LabeledContent("Sync", value: Self.text(for: syncStatus))
                } header: {
                    Text("Data")
                } footer: {
                    Text("Workouts are saved on this phone first, so logging never waits for the network.")
                }
                Section("About") {
                    LabeledContent("Version", value: version)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("You")
        }
    }

    static func text(for status: SyncService.Status) -> String {
        switch status {
        case .waitingForAccount: String(localized: "On this phone only")
        case .upToDate: String(localized: "Up to date")
        case .pending(let count): String(localized: "\(count) changes waiting")
        case .needsSignIn: String(localized: "Sign in again")
        }
    }
}

#Preview {
    SettingsScreen(version: "1.0 (1)", syncStatus: .waitingForAccount)
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
