import Foundation
import SwiftUI
import Synchronization

/// Which store holds each model. A model outside a store is in none, as before `insert`.
public enum _ModelNotes {
    private struct Note {
        weak var model: AnyObject?
        weak var context: ModelContext?
        var deleted = false
    }
    nonisolated(unsafe) private static var notes: [ObjectIdentifier: Note] = [:]
    private static let lock = NSRecursiveLock()

    static func context(of model: AnyObject) -> ModelContext? { note(of: model)?.context }
    static func wasDeleted(_ model: AnyObject) -> Bool { note(of: model)?.deleted ?? false }

    static func set(_ model: AnyObject, context: ModelContext?, deleted: Bool) {
        lock.withLock { notes[ObjectIdentifier(model)] = Note(model: model, context: context, deleted: deleted) }
    }

    public static func changed(_ model: AnyObject) { context(of: model)?.noteChange(model) }

    private static func note(of model: AnyObject) -> Note? {
        lock.withLock { notes[ObjectIdentifier(model)].flatMap { $0.model === model ? $0 : nil } }
    }
}

/// Models in the order they were added, each once.
struct ModelList {
    private var places: [ObjectIdentifier: Int] = [:]
    private var models: [(any PersistentModel)?] = []

    var all: [any PersistentModel] { models.compactMap(\.self) }
    var isEmpty: Bool { places.isEmpty }

    /// False when it was already here.
    mutating func add(_ model: any PersistentModel) -> Bool {
        guard places[ObjectIdentifier(model)] == nil else { return false }
        places[ObjectIdentifier(model)] = models.count
        models.append(model)
        return true
    }

    mutating func remove(_ model: any PersistentModel) {
        if let place = places.removeValue(forKey: ObjectIdentifier(model)) { models[place] = nil }
    }
}

/// One in-memory store. Every context of a container sees the same models, saved or not.
final class ModelStore: @unchecked Sendable {
    private let lock = NSRecursiveLock()
    private var rows: [ObjectIdentifier: ModelList] = [:]

    func rows<T: PersistentModel>(_ type: T.Type) -> [T] {
        lock.withLock { rows[ObjectIdentifier(type)]?.all ?? [] }.compactMap { $0 as? T }
    }

    /// False when it was already here.
    func insert(_ model: any PersistentModel) -> Bool {
        lock.withLock { rows[ObjectIdentifier(Swift.type(of: model)), default: ModelList()].add(model) }
    }

    func delete(_ model: any PersistentModel) {
        lock.withLock { rows[ObjectIdentifier(Swift.type(of: model))]?.remove(model) }
    }
}

public final class ModelContext {
    public static let willSave = Notification.Name("ModelContext.willSave")
    public static let didSave = Notification.Name("ModelContext.didSave")

    public let container: ModelContainer
    public var autosaveEnabled = true
    private var inserted = ModelList()
    private var changed = ModelList()
    private var deleted = ModelList()

    public var insertedModelsArray: [any PersistentModel] { inserted.all }
    public var changedModelsArray: [any PersistentModel] { changed.all }
    public var deletedModelsArray: [any PersistentModel] { deleted.all }

    public init(_ container: ModelContainer) { self.container = container }

    public var hasChanges: Bool {
        !inserted.isEmpty || !changed.isEmpty || !deleted.isEmpty
    }

    public func insert(_ model: some PersistentModel) {
        guard container.store.insert(model) else { return }
        _ModelNotes.set(model, context: self, deleted: false)
        _ = inserted.add(model)
        for link in type(of: model)._$inverses { for child in link.children(of: model) { insert(child) } }
    }

    public func delete(_ model: some PersistentModel) {
        for link in type(of: model)._$inverses { for child in link.children(of: model) { delete(child) } }
        container.store.delete(model)
        _ModelNotes.set(model, context: nil, deleted: true)
        _ = deleted.add(model)
    }

    public func delete<T: PersistentModel>(
        model: T.Type, where predicate: Predicate<T>? = nil, includeSubclasses: Bool = true
    ) throws {
        for each in try fetch(FetchDescriptor(predicate: predicate)) { delete(each) }
    }

    public func fetch<T: PersistentModel>(_ descriptor: FetchDescriptor<T>) throws -> [T] {
        DrawingWork.current?.reads += 1
        var found = container.store.rows(T.self)
        if let predicate = descriptor.predicate { found = try found.filter(predicate.evaluate) }
        if !descriptor.sortBy.isEmpty { found.sort(using: descriptor.sortBy) }
        if let offset = descriptor.fetchOffset { found = Array(found.dropFirst(offset)) }
        return descriptor.fetchLimit.map { Array(found.prefix($0)) } ?? found
    }

    public func fetchCount<T: PersistentModel>(_ descriptor: FetchDescriptor<T>) throws -> Int {
        try fetch(descriptor).count
    }

    public func fetchIdentifiers<T: PersistentModel>(
        _ descriptor: FetchDescriptor<T>
    ) throws -> [PersistentIdentifier] {
        try fetch(descriptor).map(\.persistentModelID)
    }

    public func save() throws {
        // As on the phone: a deleted row stays in its parent's list until the save.
        for model in deleted.all { leave(model) }
        inserted = ModelList()
        changed = ModelList()
        deleted = ModelList()
        NotificationCenter.default.post(name: Self.didSave, object: self)
    }

    private func leave<Model: PersistentModel>(_ model: Model) { Model._$leave(model) }

    public func rollback() {
        for model in inserted.all { container.store.delete(model) }
        inserted = ModelList()
        changed = ModelList()
        deleted = ModelList()
    }

    public func processPendingChanges() {}

    public func transaction(block: () throws -> Void) throws {
        try block()
        try save()
    }

    func noteChange(_ model: AnyObject) {
        if let model = model as? any PersistentModel { _ = changed.add(model) }
    }
}

public struct FetchDescriptor<T: PersistentModel> {
    public var predicate: Predicate<T>?
    public var sortBy: [SortDescriptor<T>]
    public var fetchLimit: Int?
    public var fetchOffset: Int?
    public var includePendingChanges = true
    public var propertiesToFetch: [PartialKeyPath<T>] = []
    public var relationshipKeyPathsForPrefetching: [PartialKeyPath<T>] = []

    public init(predicate: Predicate<T>? = nil, sortBy: [SortDescriptor<T>] = []) {
        self.predicate = predicate
        self.sortBy = sortBy
    }
}
