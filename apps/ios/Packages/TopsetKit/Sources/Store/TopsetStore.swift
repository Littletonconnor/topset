import SwiftData

/// The on-device database. Every tap writes here first and the screen updates
/// from that write, so nothing a lifter does waits on the network. Sync will
/// push these writes to the API later, from this target only.
public enum TopsetStore {
    /// Every SwiftData model the app stores. Empty until the models are
    /// generated from `packages/schema`.
    static let schema = Schema([])

    /// Opens the database.
    ///
    /// - Parameter inMemory: `true` for tests and previews, which must never
    ///   touch the database on disk.
    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
