@propertyWrapper @dynamicMemberLookup public struct Binding<Value> {
    private let read: () -> Value
    private let write: (Value) -> Void
    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) {
        read = get
        write = set
    }
    init(read: @escaping () -> Value, write: @escaping (Value) -> Void) { self.init(get: read, set: write) }
    public static func constant(_ value: Value) -> Binding<Value> { Binding(read: { value }, write: { _ in }) }
    public init(projectedValue: Binding<Value>) { self = projectedValue }
    public init?(_ base: Binding<Value?>) {
        guard let value = base.wrappedValue else { return nil }
        self.init(read: { base.wrappedValue ?? value }, write: { base.wrappedValue = $0 })
    }
    public init<V>(_ base: Binding<V>) where Value == V? {
        self.init(read: { base.wrappedValue }, write: { if let value = $0 { base.wrappedValue = value } })
    }
    public var wrappedValue: Value {
        get { read() }
        nonmutating set { write(newValue) }
    }
    public var projectedValue: Binding<Value> { self }
    public subscript<Subject>(dynamicMember keyPath: WritableKeyPath<Value, Subject>) -> Binding<Subject> {
        Binding<Subject>(read: { wrappedValue[keyPath: keyPath] }, write: { wrappedValue[keyPath: keyPath] = $0 })
    }
    public func animation(_ animation: Animation? = .default) -> Binding<Value> { self }
    public func transaction(_ transaction: Transaction) -> Binding<Value> { self }
}
extension Binding: @unchecked Sendable where Value: Sendable {}
extension Binding: Identifiable where Value: Identifiable {
    public var id: Value.ID { wrappedValue.id }
}
extension Binding: Sequence where Value: MutableCollection {
    public typealias Element = Binding<Value.Element>
    public typealias Iterator = IndexingIterator<Binding<Value>>
}
extension Binding: Collection where Value: MutableCollection {
    public typealias Index = Value.Index
    public typealias Indices = Value.Indices
    public var startIndex: Index { wrappedValue.startIndex }
    public var endIndex: Index { wrappedValue.endIndex }
    public var indices: Indices { wrappedValue.indices }
    public func index(after index: Index) -> Index { wrappedValue.index(after: index) }
    public subscript(position: Index) -> Element {
        Element(read: { wrappedValue[position] }, write: { wrappedValue[position] = $0 })
    }
}
extension Binding: BidirectionalCollection where Value: BidirectionalCollection, Value: MutableCollection {
    public func index(before index: Index) -> Index { wrappedValue.index(before: index) }
}
extension Binding: RandomAccessCollection where Value: MutableCollection, Value: RandomAccessCollection {}

final class Box<Value>: @unchecked Sendable {
    var value: Value
    init(_ value: Value) { self.value = value }
}

/// Where a view's state is: its own box, or the one it kept from the last draw.
final class Place<Value>: KeepsState, @unchecked Sendable {
    private var held: Box<Value>
    init(_ value: Value) { held = Box(value) }
    var box: AnyObject { held }
    var value: Value {
        get { held.value }
        set { held.value = newValue }
    }
    func keep(_ box: AnyObject) { if let box = box as? Box<Value> { held = box } }
}

@propertyWrapper public struct State<Value>: DynamicProperty, KeepsState {
    private let place: Place<Value>
    var box: AnyObject { place.box }
    func keep(_ box: AnyObject) { place.keep(box) }
    public init(wrappedValue: Value) { place = Place(wrappedValue) }
    public init(initialValue: Value) { place = Place(initialValue) }
    public var wrappedValue: Value {
        get { place.value }
        nonmutating set { place.value = newValue }
    }
    public var projectedValue: Binding<Value> { Binding(read: { place.value }, write: { place.value = $0 }) }
}
extension State where Value: ExpressibleByNilLiteral { public init() { self.init(wrappedValue: nil) } }
extension State: Sendable where Value: Sendable {}

@propertyWrapper @dynamicMemberLookup public struct Bindable<Value> {
    public var wrappedValue: Value
    public var projectedValue: Bindable<Value> { self }
    public init(wrappedValue: Value) where Value: AnyObject & Observable { self.wrappedValue = wrappedValue }
    public init(_ wrappedValue: Value) { self.wrappedValue = wrappedValue }
    public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<Value, Subject>) -> Binding<Subject> {
        let value = wrappedValue
        return Binding(read: { value[keyPath: keyPath] }, write: { value[keyPath: keyPath] = $0 })
    }
}

@propertyWrapper public struct AppStorage<Value>: DynamicProperty, KeepsState {
    private let place: Place<Value>
    /// Set where two views share a key, so one sees what the other wrote.
    private var defaults: Binding<Value>?
    var box: AnyObject { place.box }
    func keep(_ box: AnyObject) { place.keep(box) }
    private init(place: Place<Value>) { self.place = place }
    public var wrappedValue: Value {
        get { defaults?.wrappedValue ?? place.value }
        nonmutating set {
            if let defaults { defaults.wrappedValue = newValue } else { place.value = newValue }
        }
    }
    public var projectedValue: Binding<Value> {
        defaults ?? Binding(read: { place.value }, write: { place.value = $0 })
    }
}
extension AppStorage {
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Bool {
        self.init(place: Place(wrappedValue))
    }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Int {
        self.init(place: Place(wrappedValue))
    }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Double {
        self.init(place: Place(wrappedValue))
    }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == String {
        self.init(place: Place(wrappedValue))
    }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Data {
        self.init(place: Place(wrappedValue))
    }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil)
    where Value: RawRepresentable, Value.RawValue == String { self.init(place: Place(wrappedValue)) }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil)
    where Value: RawRepresentable, Value.RawValue == Int { self.init(place: Place(wrappedValue)) }
}
extension AppStorage where Value: ExpressibleByNilLiteral {
    public init(_ key: String, store: UserDefaults? = nil) where Value == Bool? { self.init(place: Place(nil)) }
    public init(_ key: String, store: UserDefaults? = nil) where Value == Int? { self.init(place: Place(nil)) }
    public init(_ key: String, store: UserDefaults? = nil) where Value == Double? { self.init(place: Place(nil)) }
    public init(_ key: String, store: UserDefaults? = nil) where Value == String? { self.init(place: Place(nil)) }
    public init(_ key: String, store: UserDefaults? = nil) where Value == Data? {
        self.init(place: Place(nil))
        defaults = Binding(
            read: { UserDefaults.standard.data(forKey: key) }, write: { UserDefaults.standard.set($0, forKey: key) })
    }
}

@propertyWrapper public struct FocusState<Value: Hashable>: DynamicProperty {
    @propertyWrapper public struct Binding {
        let place: Place<Value>
        public var wrappedValue: Value {
            get { place.value }
            nonmutating set { place.value = newValue }
        }
        public var projectedValue: Binding { self }
    }
    private let place: Place<Value>
    public init() where Value == Bool { place = Place(false) }
    public init<T>() where Value == T?, T: Hashable { place = Place(nil) }
    public var wrappedValue: Value {
        get { place.value }
        nonmutating set { place.value = newValue }
    }
    public var projectedValue: FocusState<Value>.Binding { Binding(place: place) }
}

@propertyWrapper public struct AccessibilityFocusState<Value: Hashable>: DynamicProperty {
    @propertyWrapper public struct Binding {
        let place: Place<Value>
        public var wrappedValue: Value {
            get { place.value }
            nonmutating set { place.value = newValue }
        }
        public var projectedValue: Binding { self }
    }
    private let place: Place<Value>
    public init() where Value == Bool { place = Place(false) }
    public init<T>() where Value == T?, T: Hashable { place = Place(nil) }
    public var wrappedValue: Value {
        get { place.value }
        nonmutating set { place.value = newValue }
    }
    public var projectedValue: AccessibilityFocusState<Value>.Binding { Binding(place: place) }
}

@propertyWrapper public struct GestureState<Value>: DynamicProperty {
    let place: Place<Value>
    public init(wrappedValue: Value) { place = Place(wrappedValue) }
    public init(initialValue: Value) { place = Place(initialValue) }
    public var wrappedValue: Value { place.value }
    public var projectedValue: GestureState<Value> { self }
}

@propertyWrapper public struct ScaledMetric<Value: BinaryFloatingPoint>: DynamicProperty {
    public let wrappedValue: Value
    public init(wrappedValue: Value) { self.wrappedValue = wrappedValue }
    public init(wrappedValue: Value, relativeTo: Font.TextStyle) { self.wrappedValue = wrappedValue }
}

@propertyWrapper public struct Namespace: DynamicProperty {
    public struct ID: Hashable, Sendable {}
    public init() {}
    public var wrappedValue: ID { ID() }
}
