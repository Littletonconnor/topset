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
        guard !inMemory else {
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return try ModelContainer(
                for: schema, migrationPlan: TopsetMigrationPlan.self, configurations: configuration)
        }
        let configuration = ModelConfiguration(schema: schema)
        return try openOnDisk(at: configuration.url, setAsideIn: setAsideFolder)
    }

    /// Where a database that wouldn't open is kept: beside the live one, never deleted.
    static var setAsideFolder: URL {
        URL.applicationSupportDirectory.appending(path: "Set aside", directoryHint: .isDirectory)
    }

    /// Opens the database at `url`, never losing what is in it. An update
    /// whose models changed opens it through its migration plan; failing
    /// that, by inferring the change, as Core Data does for an added field.
    /// Only a database that still won't open, though it can be read, is
    /// moved whole into `setAsideIn` and a fresh one opens, so the app
    /// starts instead of crashing at every launch until it is deleted, and
    /// the account brings back everything it synced. A database that can't
    /// be read at all, as before the first unlock, is left alone.
    static func openOnDisk(at url: URL, setAsideIn folder: URL) throws -> ModelContainer {
        // A fresh install has no Application Support yet; CoreData would log
        // a long "Failed to create file" error before making it itself.
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let schema = Schema(versionedSchema: TopsetSchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, url: url)
        do {
            return try ModelContainer(
                for: schema, migrationPlan: TopsetMigrationPlan.self, configurations: configuration)
        } catch {
            Diagnostics.report(error, area: "store.open")
        }
        do {
            let container = try ModelContainer(for: schema, configurations: configuration)
            Diagnostics.note("database opened by inferring its change", area: "store")
            return container
        } catch {
            Diagnostics.report(error, area: "store.open-inferred")
        }
        // Read the file itself: file protection seals its contents before the
        // first unlock while its permissions still say it can be read.
        try readHeader(of: url)
        let moved = try setAside(url, in: folder)
        Diagnostics.note("database set aside", area: "store", ["files": .int(moved)])
        return try ModelContainer(for: schema, migrationPlan: TopsetMigrationPlan.self, configurations: configuration)
    }

    /// Reads the first bytes of the database at `url`, and throws when it
    /// can't be read, as when file protection seals it before the first
    /// unlock. A database is set aside only once this has read it.
    static func readHeader(of url: URL) throws {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        _ = try handle.read(upToCount: 16)
    }

    /// Moves the database at `url` and its companion files (the write-ahead
    /// log, shared memory, external storage) into a new dated folder in
    /// `folder`, named by the time in seconds. Returns how many it moved.
    static func setAside(_ url: URL, in folder: URL, now: Date = .now) throws -> Int {
        let files = FileManager.default
        let directory = url.deletingLastPathComponent()
        let name = url.lastPathComponent
        let support = ".\(url.deletingPathExtension().lastPathComponent)_SUPPORT"
        let target = folder.appending(path: "\(Int(now.timeIntervalSince1970))", directoryHint: .isDirectory)
        try files.createDirectory(at: target, withIntermediateDirectories: true)
        let companions = try files.contentsOfDirectory(atPath: directory.path(percentEncoded: false))
            .filter { $0.hasPrefix(name) || $0 == support }
        for companion in companions {
            try files.moveItem(at: directory.appending(path: companion), to: target.appending(path: companion))
        }
        return companions.count
    }
}

/// The shape of the database on testers' phones. TestFlight builds carry it,
/// so a change here must be one Core Data can infer: a new model, or a new
/// property that is optional or has a default. A rename, a type change or a
/// new required property adds V2 beside this one and a migration stage below
/// (`apps/ios/AGENTS.md`), so a lifter's log carries over to the update.
public enum TopsetSchemaV1: VersionedSchema {
    public static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    public static var models: [any PersistentModel.Type] {
        [
            Athlete.self, Workout.self, WorkoutExercise.self, WorkoutSet.self, ExerciseStats.self, OutboxEntry.self,
            Program.self, ProgramVersion.self, Proposal.self, ChangeEntry.self, SessionOverride.self,
            CustomExercise.self, Preferences.self, Gym.self, AIConnection.self, BodyMetric.self, SavedReport.self,
            ImportBatch.self, FeedbackMessage.self, HomeLayoutState.self, HomeInsight.self, HomeInsightEvent.self,
            InsightBlock.self, LifterGoal.self, FriendsState.self, FriendPageState.self,
            FriendPhotoState.self, FriendLiftsState.self, SyncedWorkout.self, UnansweredSave.self,
            LinkUpload.self,
        ]
    }
}

public enum TopsetMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] { [TopsetSchemaV1.self] }
    public static var stages: [MigrationStage] { [] }
}
