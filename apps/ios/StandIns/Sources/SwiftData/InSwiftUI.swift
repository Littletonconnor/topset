import Foundation
import SwiftUI

// What SwiftData adds to SwiftUI. A screen that uses it imports SwiftData too, or a Mac refuses it.

extension EnvironmentValues {
    private enum DatabaseKey: EnvironmentKey { static var defaultValue: ModelContext? { nil } }
    public var modelContext: ModelContext {
        get {
            guard let context = self[DatabaseKey.self] else { fatalError("Set .modelContainer(_:) on a parent") }
            return context
        }
        set { self[DatabaseKey.self] = newValue }
    }
}
extension View {
    nonisolated public func modelContainer(_ container: ModelContainer) -> some View {
        Modified(
            self,
            .sets { values in
                nonisolated(unsafe) var main: ModelContext?
                MainActor.assumeIsolated { main = container.mainContext }
                if let main { values.modelContext = main }
            })
    }
    nonisolated public func modelContainer(
        for types: any PersistentModel.Type, inMemory: Bool = false, isAutosaveEnabled: Bool = true,
        isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }
    ) -> some View { Modified(self) }
    nonisolated public func modelContainer(
        for types: [any PersistentModel.Type], inMemory: Bool = false, isAutosaveEnabled: Bool = true,
        isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }
    ) -> some View { Modified(self) }
    nonisolated public func modelContext(_ context: ModelContext) -> some View {
        Modified(self, .sets { $0.modelContext = context })
    }
}
extension Scene {
    nonisolated public func modelContainer(_ container: ModelContainer) -> some Scene { ModifiedScene() }
}
@MainActor @preconcurrency public struct Query<Element: PersistentModel, Result>: DynamicProperty, ReadsEnvironment {
    private final class Rows {
        var context: ModelContext?
        var found: [Element]?
    }
    private let rows = Rows()
    private let descriptor: FetchDescriptor<Element>
    public var wrappedValue: Result {
        // What the query itself reads isn't work the view's body does.
        let found = DrawingWork.$current.withValue(nil) {
            (try? rows.found ?? modelContext.fetch(descriptor)) ?? []
        }
        rows.found = found
        guard let result = found as? Result else { fatalError("A query answers with a list") }
        return result
    }
    public var modelContext: ModelContext {
        guard let context = rows.context else { fatalError("Set .modelContainer(_:) on a parent") }
        return context
    }
    public var fetchError: (any Error)? { nil }
    public func take(_ values: EnvironmentValues) {
        rows.context = values.modelContext
        rows.found = nil
    }
    public init(_ descriptor: FetchDescriptor<Element>, animation: Animation? = nil) { self.descriptor = descriptor }
    public init(filter: Predicate<Element>? = nil, sort: [SortDescriptor<Element>] = [], animation: Animation? = nil) {
        descriptor = FetchDescriptor(predicate: filter, sortBy: sort)
    }
    public init<Value: Comparable>(
        filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value> & Sendable, order: SortOrder = .forward,
        animation: Animation? = nil
    ) { descriptor = FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]) }
    public init<Value: Comparable>(
        filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value?> & Sendable, order: SortOrder = .forward,
        animation: Animation? = nil
    ) { descriptor = FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(sort, order: order)]) }
}
extension Query where Result == [Element] { public init() { self.init(FetchDescriptor<Element>()) } }

@attached(accessor) @attached(peer, names: prefixed(_)) public macro Query() =
    #externalMacro(module: "StandInMacros", type: "QueryMacro")
@attached(accessor) @attached(peer, names: prefixed(_)) public macro Query<Element: PersistentModel>(
    _ descriptor: FetchDescriptor<Element>, animation: Animation? = nil
) = #externalMacro(module: "StandInMacros", type: "QueryMacro")
@attached(accessor) @attached(peer, names: prefixed(_)) public macro Query<Element: PersistentModel>(
    filter: Predicate<Element>? = nil, sort: [SortDescriptor<Element>] = [], animation: Animation? = nil
) = #externalMacro(module: "StandInMacros", type: "QueryMacro")
@attached(accessor) @attached(peer, names: prefixed(_)) public macro Query<Element: PersistentModel, Value: Comparable>(
    filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value>, order: SortOrder = .forward,
    animation: Animation? = nil
) = #externalMacro(module: "StandInMacros", type: "QueryMacro")
@attached(accessor) @attached(peer, names: prefixed(_)) public macro Query<Element: PersistentModel, Value: Comparable>(
    filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value?>, order: SortOrder = .forward,
    animation: Animation? = nil
) = #externalMacro(module: "StandInMacros", type: "QueryMacro")
