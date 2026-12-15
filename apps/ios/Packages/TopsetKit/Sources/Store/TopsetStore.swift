import Foundation
import SwiftData

/// The on-device database. Every tap writes here first and the screen updates
/// from that write, so nothing a lifter does waits on the network. Sync pushes
/// these writes to the API afterwards, from this target only.
public enum TopsetStore {
    /// Opens the database.
    ///
    /// - Parameter inMemory: `true` for tests and previews, which must never
    ///   touch the database on disk.
    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(versionedSchema: TopsetSchemaV1.self)
        if !inMemory {
            // The store lives in Application Support, which a fresh install
            // doesn't have yet. CoreData would log a long "Failed to create
            // file" error on first launch before making the folder itself.
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        }
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, migrationPlan: TopsetMigrationPlan.self, configurations: configuration)
    }
}

/// The first shipped shape of the database. Nothing has reached a tester's
/// phone yet, so models are still added here. Once a build ships, a change
/// adds V2 beside it and a migration stage below, so data on testers' phones
/// carries over instead of the app failing to open its store.
public enum TopsetSchemaV1: VersionedSchema {
    public static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    public static var models: [any PersistentModel.Type] {
        [
            Athlete.self, Workout.self, WorkoutExercise.self, WorkoutSet.self, ExerciseStats.self, OutboxEntry.self,
            Program.self, ProgramVersion.self, Proposal.self, ChangeEntry.self, SessionOverride.self,
            CustomExercise.self, Preferences.self, Gym.self, AIConnection.self, BodyMetric.self, SavedReport.self,
            ImportBatch.self, FeedbackMessage.self, HomeLayoutState.self, HomeInsight.self, HomeInsightEvent.self,
            InsightBlock.self, LifterGoal.self,
        ]
    }
}

public enum TopsetMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] { [TopsetSchemaV1.self] }
    public static var stages: [MigrationStage] { [] }
}
