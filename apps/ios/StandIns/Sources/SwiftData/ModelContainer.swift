import Foundation

public final class ModelContainer: Sendable, Equatable {
    let store = ModelStore()
    public let schema: Schema
    public let configurations: Set<ModelConfiguration>
    @MainActor public private(set) lazy var mainContext = ModelContext(self)

    public init(
        for schema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)? = nil,
        configurations: ModelConfiguration...
    ) throws {
        self.schema = schema
        self.configurations = Set(configurations)
    }

    public init(
        for types: any PersistentModel.Type..., migrationPlan: (any SchemaMigrationPlan.Type)? = nil,
        configurations: ModelConfiguration...
    ) throws {
        schema = Schema(types)
        self.configurations = Set(configurations)
    }

    public func erase() throws {}

    public static func == (lhs: ModelContainer, rhs: ModelContainer) -> Bool { lhs === rhs }
}

public struct ModelConfiguration: Hashable, Sendable {
    public let name: String
    public let url: URL
    public let isStoredInMemoryOnly: Bool

    public init(
        _ name: String? = nil, schema: Schema? = nil, isStoredInMemoryOnly: Bool = false, allowsSave: Bool = true
    ) {
        self.name = name ?? "default"
        self.isStoredInMemoryOnly = isStoredInMemoryOnly
        url = URL.temporaryDirectory.appending(path: "\(name ?? "default").store")
    }

    public init(_ name: String? = nil, schema: Schema? = nil, url: URL, allowsSave: Bool = true) {
        self.name = name ?? "default"
        self.url = url
        isStoredInMemoryOnly = false
    }
}

public final class Schema: Sendable {
    public struct Version: Hashable, Comparable, Sendable {
        let numbers: [Int]

        public init(_ major: Int, _ minor: Int, _ patch: Int) { numbers = [major, minor, patch] }

        public static func < (lhs: Self, rhs: Self) -> Bool { lhs.numbers.lexicographicallyPrecedes(rhs.numbers) }
    }

    public final class Entity: Sendable {
        public let name: String

        init(name: String) { self.name = name }
    }

    public final class Attribute: Sendable {
        public struct Option: Sendable {
            public static let unique = Option()
            public static let externalStorage = Option()
            public static let ephemeral = Option()
            public static let spotlight = Option()
            public static let allowsCloudEncryption = Option()
            public static let preserveValueOnDeletion = Option()
        }
    }

    public final class Relationship: Sendable {
        public struct Option: Sendable {
            public static let unique = Option()
        }

        public enum DeleteRule: Sendable { case noAction, nullify, cascade, deny }
    }

    public let entities: [Entity]

    public init(_ types: [any PersistentModel.Type], version: Version = Version(1, 0, 0)) {
        entities = types.map { Entity(name: String(describing: $0)) }
    }

    public convenience init(versionedSchema: any VersionedSchema.Type) {
        self.init(versionedSchema.models, version: versionedSchema.versionIdentifier)
    }
}

public protocol VersionedSchema {
    static var versionIdentifier: Schema.Version { get }
    static var models: [any PersistentModel.Type] { get }
}

public protocol SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { get }
    static var stages: [MigrationStage] { get }
}

public enum MigrationStage {
    case lightweight(fromVersion: any VersionedSchema.Type, toVersion: any VersionedSchema.Type)
    case custom(
        fromVersion: any VersionedSchema.Type, toVersion: any VersionedSchema.Type,
        willMigrate: ((ModelContext) throws -> Void)?, didMigrate: ((ModelContext) throws -> Void)?)
}

public protocol ModelExecutor: Executor {
    var modelContext: ModelContext { get }
}

public final class DefaultSerialModelExecutor: ModelExecutor, SerialExecutor, @unchecked Sendable {
    public let modelContext: ModelContext
    private let queue = DispatchQueue(label: "DefaultSerialModelExecutor")

    public init(modelContext: ModelContext) { self.modelContext = modelContext }

    public func enqueue(_ job: consuming ExecutorJob) {
        let job = UnownedJob(job)
        queue.async { job.runSynchronously(on: self.asUnownedSerialExecutor()) }
    }

    public func asUnownedSerialExecutor() -> UnownedSerialExecutor { UnownedSerialExecutor(ordinary: self) }
}

public protocol ModelActor: Actor {
    nonisolated var modelContainer: ModelContainer { get }
    nonisolated var modelExecutor: any ModelExecutor { get }
}

extension ModelActor {
    public nonisolated var unownedExecutor: UnownedSerialExecutor {
        guard let executor = modelExecutor as? any SerialExecutor else { return MainActor.sharedUnownedExecutor }
        return executor.asUnownedSerialExecutor()
    }
    public var modelContext: ModelContext { modelExecutor.modelContext }

    public subscript<T: PersistentModel>(id: PersistentIdentifier, as type: T.Type) -> T? {
        try? modelContext.fetch(FetchDescriptor<T>()).first { $0.persistentModelID == id }
    }
}
