import Activities
import AppIntents

/// A lift the One lift widget can follow, from the app's snapshot.
nonisolated struct LiftEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Lift"
    static let defaultQuery = LiftQuery()

    /// The catalog slug, such as "barbell-bench-press".
    let id: String
    let name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }

    init(_ lift: WidgetSnapshot.Lift) {
        id = lift.id
        name = lift.name
    }
}

/// The lifts on offer in Edit Widget: the snapshot's, most-trained first.
nonisolated struct LiftQuery: EntityQuery {
    func entities(for identifiers: [LiftEntity.ID]) async throws -> [LiftEntity] {
        Self.lifts(in: WidgetSnapshotStore.read()).filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [LiftEntity] {
        Self.lifts(in: WidgetSnapshotStore.read())
    }

    /// The most-trained lift, so a new widget needs no setup.
    func defaultResult() async -> LiftEntity? {
        Self.lifts(in: WidgetSnapshotStore.read()).first
    }

    static func lifts(in snapshot: WidgetSnapshot) -> [LiftEntity] {
        snapshot.lifts.map(LiftEntity.init)
    }
}
