import Foundation

public struct PersistentIdentifier: Hashable, Comparable, Codable, Sendable {
    let number: UInt

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.number < rhs.number }
}

public protocol PersistentModel: AnyObject, Observable, Hashable, Identifiable {
    static var _$inverses: [any _InverseLink] { get }
    /// Takes a deleted model out of its parents' lists.
    static func _$leave(_ model: Self)
}

extension PersistentModel {
    public var persistentModelID: PersistentIdentifier {
        PersistentIdentifier(number: UInt(bitPattern: ObjectIdentifier(self).hashValue))
    }
    public var id: PersistentIdentifier { persistentModelID }
    public var modelContext: ModelContext? { _ModelNotes.context(of: self) }
    public var isDeleted: Bool { _ModelNotes.wasDeleted(self) }
    public var hasChanges: Bool { modelContext?.hasChanges ?? false }

    public static func == (lhs: Self, rhs: Self) -> Bool { lhs === rhs }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}

/// Two ends of a relationship: the parent's list or single value, and the child's way back.
public protocol _InverseLink {
    var child: AnyKeyPath { get }
    func childMoved(_ child: AnyObject, from old: AnyObject?, to new: AnyObject?)
    func parentChanged(_ parent: AnyObject, from old: Any, to new: Any)
    func children(of parent: AnyObject) -> [any PersistentModel]
}

public struct _Inverse<Parent: PersistentModel, Child: PersistentModel>: _InverseLink {
    let list: ReferenceWritableKeyPath<Parent, [Child]>
    let back: ReferenceWritableKeyPath<Child, Parent?>

    public init(_ list: ReferenceWritableKeyPath<Parent, [Child]>, _ back: ReferenceWritableKeyPath<Child, Parent?>) {
        self.list = list
        self.back = back
    }

    public var child: AnyKeyPath { back }

    public func childMoved(_ child: AnyObject, from old: AnyObject?, to new: AnyObject?) {
        guard let child = child as? Child else { return }
        if let old = old as? Parent, old[keyPath: list].contains(where: { $0 === child }) {
            old[keyPath: list].removeAll { $0 === child }
        }
        if let new = new as? Parent, !new[keyPath: list].contains(where: { $0 === child }) {
            // SwiftData gives a list back in no set order. The newest first, so whatever counts on the order
            // its rows were added in fails here and not now and then on a Mac.
            new[keyPath: list].insert(child, at: 0)
        }
    }

    public func parentChanged(_ parent: AnyObject, from old: Any, to new: Any) {
        guard let parent = parent as? Parent, let old = old as? [Child], let new = new as? [Child] else { return }
        for child in old where child[keyPath: back] === parent && !new.contains(where: { $0 === child }) {
            child[keyPath: back] = nil
        }
        for child in new where child[keyPath: back] !== parent { child[keyPath: back] = parent }
    }

    public func children(of parent: AnyObject) -> [any PersistentModel] {
        (parent as? Parent)?[keyPath: list] ?? []
    }
}

/// Keeps both ends of a relationship in step after one is written. Plain values have no other end.
@_disfavoredOverload
public func _relate<Model: PersistentModel, Value>(
    _ model: Model, _ keyPath: KeyPath<Model, Value>, _ old: Value, _ new: Value
) {}

public func _relate<Model: PersistentModel, Other: PersistentModel>(
    _ model: Model, _ keyPath: KeyPath<Model, Other?>, _ old: Other?, _ new: Other?
) {
    guard old !== new else { return }
    Other._$inverses.first { $0.child == keyPath }?.childMoved(model, from: old, to: new)
    if let context = old?.modelContext ?? new?.modelContext, model.modelContext == nil, !model.isDeleted {
        context.insert(model)
    }
    for link in Model._$inverses { link.parentChanged(model, from: old as Any, to: new as Any) }
    if let context = model.modelContext, let new, new.modelContext == nil, !new.isDeleted { context.insert(new) }
}

public func _relate<Model: PersistentModel, Other: PersistentModel>(
    _ model: Model, _ keyPath: KeyPath<Model, [Other]>, _ old: [Other], _ new: [Other]
) {
    for link in Model._$inverses { link.parentChanged(model, from: old, to: new) }
    if let context = model.modelContext {
        for child in new where child.modelContext == nil && !child.isDeleted { context.insert(child) }
    }
}

/// A parent that holds one child, not a list.
public struct _InverseOne<Parent: PersistentModel, Child: PersistentModel>: _InverseLink {
    let one: ReferenceWritableKeyPath<Parent, Child?>
    let back: ReferenceWritableKeyPath<Child, Parent?>

    public var child: AnyKeyPath { back }

    public func childMoved(_ child: AnyObject, from old: AnyObject?, to new: AnyObject?) {
        guard let child = child as? Child else { return }
        if let old = old as? Parent, old[keyPath: one] === child { old[keyPath: one] = nil }
        if let new = new as? Parent, new[keyPath: one] !== child { new[keyPath: one] = child }
    }

    public func parentChanged(_ parent: AnyObject, from old: Any, to new: Any) {
        guard let parent = parent as? Parent else { return }
        if let old = old as? Child, old !== parent[keyPath: one], old[keyPath: back] === parent {
            old[keyPath: back] = nil
        }
        if let new = new as? Child, new === parent[keyPath: one], new[keyPath: back] !== parent {
            new[keyPath: back] = parent
        }
    }

    public func children(of parent: AnyObject) -> [any PersistentModel] {
        (parent as? Parent)?[keyPath: one].map { [$0] } ?? []
    }
}

public func _inverse<Parent: PersistentModel, Child: PersistentModel>(
    _ list: ReferenceWritableKeyPath<Parent, [Child]>, _ back: ReferenceWritableKeyPath<Child, Parent?>
) -> _Inverse<Parent, Child> { _Inverse(list, back) }

public func _inverse<Parent: PersistentModel, Child: PersistentModel>(
    _ one: ReferenceWritableKeyPath<Parent, Child?>, _ back: ReferenceWritableKeyPath<Child, Parent?>
) -> _InverseOne<Parent, Child> { _InverseOne(one: one, back: back) }

/// A deleted model lets go of its parent. A plain optional value stays as it was.
@_disfavoredOverload
public func _leave<Model: PersistentModel, Value>(_ model: Model, _ keyPath: KeyPath<Model, Value>) {}

public func _leave<Model: PersistentModel, Other: PersistentModel>(
    _ model: Model, _ keyPath: ReferenceWritableKeyPath<Model, Other?>
) {
    if Other._$inverses.contains(where: { $0.child == keyPath }) { model[keyPath: keyPath] = nil }
}
