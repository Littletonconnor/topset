public protocol EnvironmentKey {
    associatedtype Value
    static var defaultValue: Value { get }
}

@attached(accessor) @attached(peer, names: prefixed(__Key_))
public macro Entry() = #externalMacro(module: "StandInMacros", type: "EntryMacro")

@freestanding(declaration) public macro Preview(
    _ name: String? = nil, traits: PreviewTrait..., @ViewBuilder body: @escaping @MainActor () -> any View
) = #externalMacro(module: "StandInMacros", type: "PreviewMacro")
@attached(peer) public macro Previewable() = #externalMacro(module: "StandInMacros", type: "MarkerMacro")
public struct PreviewTrait: Sendable {
    public static let sizeThatFitsLayout = PreviewTrait(), portrait = PreviewTrait(), landscapeLeft = PreviewTrait()
    public static let defaultLayout = PreviewTrait()
    public static func fixedLayout(width: CGFloat, height: CGFloat) -> PreviewTrait { PreviewTrait() }
}

@propertyWrapper public struct Environment<Value>: DynamicProperty, ReadsEnvironment {
    private let values = Box(EnvironmentValues())
    private let read: (EnvironmentValues) -> Value
    public init(_ keyPath: KeyPath<EnvironmentValues, Value>) { read = { $0[keyPath: keyPath] } }
    public init(_ type: Value.Type) where Value: AnyObject & Observable {
        read = {
            guard let object = $0.objects[ObjectIdentifier(type)] as? Value else {
                fatalError("No \(type) in the environment: a parent sets it with .environment(_:)")
            }
            return object
        }
    }
    public init<T: AnyObject & Observable>(_ type: T.Type) where Value == T? {
        read = { $0.objects[ObjectIdentifier(type)] as? T }
    }
    public var wrappedValue: Value { read(values.value) }
    public func take(_ values: EnvironmentValues) { self.values.value = values }
}
extension Environment: @unchecked Sendable where Value: Sendable {}

@MainActor public struct DismissAction {
    var close: () -> Void = {}
    nonisolated init() {}
    public func callAsFunction() { close() }
}
@MainActor public struct DismissSearchAction {
    nonisolated init() {}
    public func callAsFunction() {}
}
@MainActor public struct RefreshAction { public func callAsFunction() async {} }
@MainActor public struct RequestReviewAction {
    nonisolated init() {}
    public func callAsFunction() {}
}
@MainActor public struct OpenURLAction {
    public struct Result: Sendable {
        public static let handled = Result(), discarded = Result(), systemAction = Result()
        public static func systemAction(_ url: URL) -> Result { Result() }
    }
    nonisolated init() {}
    public init(handler: @escaping (URL) -> Result) {}
    public func callAsFunction(_ url: URL) {}
    public func callAsFunction(_ url: URL, completion: @escaping (Bool) -> Void) {}
}

public enum ColorScheme: CaseIterable, Sendable { case light, dark }
public enum ColorSchemeContrast: CaseIterable, Sendable { case standard, increased }
public enum ScenePhase: Comparable, Sendable { case background, inactive, active }
public enum LayoutDirection: Sendable { case leftToRight, rightToLeft }
public enum UserInterfaceSizeClass: Sendable { case compact, regular }
public enum EditMode: Sendable {
    case inactive, transient, active
    public var isEditing: Bool { self != .inactive }
}
public enum TabViewBottomAccessoryPlacement: Sendable { case inline, expanded }

public enum DynamicTypeSize: Hashable, Comparable, CaseIterable, Sendable {
    case xSmall, small, medium, large, xLarge, xxLarge, xxxLarge
    case accessibility1, accessibility2, accessibility3, accessibility4, accessibility5
    public var isAccessibilitySize: Bool { self >= .accessibility1 }
}

public struct EnvironmentValues {
    private var values: [ObjectIdentifier: Any] = [:]
    /// Observable objects, by type.
    var objects: [ObjectIdentifier: AnyObject] = [:]
    public init() {}
    public subscript<K: EnvironmentKey>(key: K.Type) -> K.Value {
        get { values[ObjectIdentifier(key)] as? K.Value ?? key.defaultValue }
        set { values[ObjectIdentifier(key)] = newValue }
    }
    public internal(set) var dismiss = DismissAction()
    public var isPresented: Bool { false }
    public var isSearching: Bool { false }
    public var dismissSearch: DismissSearchAction { DismissSearchAction() }
    public var openURL: OpenURLAction {
        get { OpenURLAction() }
        set {}
    }
    public var refresh: RefreshAction? { nil }
    public var requestReview: RequestReviewAction { RequestReviewAction() }
    public var colorScheme = ColorScheme.light
    public var colorSchemeContrast: ColorSchemeContrast { .standard }
    public var dynamicTypeSize = DynamicTypeSize.large
    public var scenePhase = ScenePhase.active
    public var editMode: Binding<EditMode>?
    public var isEnabled = true
    public var isFocused: Bool { false }
    public var isLuminanceReduced = false
    public var layoutDirection = LayoutDirection.leftToRight
    public var locale = Locale.current
    public var calendar = Calendar.current
    public var timeZone = TimeZone.current
    public var displayScale: CGFloat = 3
    public var pixelLength: CGFloat { 1 / 3 }
    public var font: Font?
    public var lineLimit: Int?
    public var horizontalSizeClass: UserInterfaceSizeClass?
    public var verticalSizeClass: UserInterfaceSizeClass?
    public var accessibilityReduceMotion: Bool { false }
    public var accessibilityReduceTransparency: Bool { false }
    public var accessibilityDifferentiateWithoutColor: Bool { false }
    public var accessibilityVoiceOverEnabled: Bool { false }
    public var accessibilitySwitchControlEnabled: Bool { false }
    public var tabViewBottomAccessoryPlacement: TabViewBottomAccessoryPlacement? { nil }
}

public protocol PreferenceKey {
    associatedtype Value
    static var defaultValue: Value { get }
    static func reduce(value: inout Value, nextValue: () -> Value)
}

extension View {
    nonisolated public func environment<V>(_ keyPath: WritableKeyPath<EnvironmentValues, V>, _ value: V) -> some View {
        Modified(self, .sets { $0[keyPath: keyPath] = value })
    }
    nonisolated public func environment<T: AnyObject & Observable>(_ object: T?) -> some View {
        Modified(self, .sets { $0.objects[ObjectIdentifier(T.self)] = object })
    }
    nonisolated public func transformEnvironment<V>(
        _ keyPath: WritableKeyPath<EnvironmentValues, V>, transform: @escaping (inout V) -> Void
    ) -> some View { Modified(self, .sets { transform(&$0[keyPath: keyPath]) }) }
    nonisolated public func preference<K: PreferenceKey>(key: K.Type = K.self, value: K.Value) -> some View {
        Modified(self)
    }
    nonisolated public func onPreferenceChange<K: PreferenceKey>(
        _ key: K.Type = K.self, perform action: @escaping (K.Value) -> Void
    ) -> some View where K.Value: Equatable { Modified(self) }
    nonisolated public func anchorPreference<A, K: PreferenceKey>(
        key: K.Type = K.self, value: Anchor<A>.Source, transform: @escaping (Anchor<A>) -> K.Value
    ) -> some View { Modified(self) }
    nonisolated public func overlayPreferenceValue<K: PreferenceKey>(
        _ key: K.Type = K.self, alignment: Alignment = .center,
        @ViewBuilder _ transform: @escaping (K.Value) -> some View
    ) -> some View { Modified(self) }
    nonisolated public func backgroundPreferenceValue<K: PreferenceKey>(
        _ key: K.Type = K.self, alignment: Alignment = .center,
        @ViewBuilder _ transform: @escaping (K.Value) -> some View
    ) -> some View { Modified(self) }
    nonisolated public func defaultAppStorage(_ store: UserDefaults) -> some View { Modified(self) }
}
