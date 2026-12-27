import Foundation
import SwiftUI

// What SwiftData adds to SwiftUI. A screen that uses it imports SwiftData too, or a Mac refuses it.

extension EnvironmentValues {
    public var modelContext: ModelContext {
        get { fatalError("Stand-in views have no database") }
        set {}
    }
}
extension View {
    nonisolated public func modelContainer(_ container: ModelContainer) -> some View { Modified(self) }
    nonisolated public func modelContainer(
        for types: any PersistentModel.Type, inMemory: Bool = false, isAutosaveEnabled: Bool = true,
        isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }
    ) -> some View { Modified(self) }
    nonisolated public func modelContainer(
        for types: [any PersistentModel.Type], inMemory: Bool = false, isAutosaveEnabled: Bool = true,
        isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }
    ) -> some View { Modified(self) }
    nonisolated public func modelContext(_ context: ModelContext) -> some View { Modified(self) }
}
extension Scene {
    nonisolated public func modelContainer(_ container: ModelContainer) -> some Scene { ModifiedScene() }
}
@MainActor @preconcurrency public struct Query<Element: PersistentModel, Result>: DynamicProperty {
    public var wrappedValue: Result { fatalError("Stand-in queries are never read") }
    public var modelContext: ModelContext { fatalError() }
    public var fetchError: (any Error)? { nil }
    public init(_ descriptor: FetchDescriptor<Element>, animation: Animation? = nil) {}
    public init(filter: Predicate<Element>? = nil, sort: [SortDescriptor<Element>] = [], animation: Animation? = nil) {}
    public init<Value: Comparable>(
        filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value> & Sendable, order: SortOrder = .forward,
        animation: Animation? = nil
    ) {}
    public init<Value: Comparable>(
        filter: Predicate<Element>? = nil, sort: KeyPath<Element, Value?> & Sendable, order: SortOrder = .forward,
        animation: Animation? = nil
    ) {}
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
