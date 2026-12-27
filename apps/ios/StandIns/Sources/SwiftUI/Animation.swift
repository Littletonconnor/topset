public struct Animation: Equatable, Sendable {
    public static let `default` = Animation(), linear = Animation(), easeIn = Animation(), easeOut = Animation()
    public static let easeInOut = Animation(), smooth = Animation(), snappy = Animation(), bouncy = Animation()
    public static let spring = Animation(), interactiveSpring = Animation()
    public static func linear(duration: TimeInterval) -> Animation { Animation() }
    public static func easeIn(duration: TimeInterval) -> Animation { Animation() }
    public static func easeOut(duration: TimeInterval) -> Animation { Animation() }
    public static func easeInOut(duration: TimeInterval) -> Animation { Animation() }
    public static func smooth(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation() }
    public static func snappy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation() }
    public static func bouncy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation { Animation() }
    public static func spring(duration: TimeInterval = 0.5, bounce: Double = 0, blendDuration: Double = 0) -> Animation
    { Animation() }
    public static func spring(response: Double, dampingFraction: Double = 0.825, blendDuration: TimeInterval = 0)
        -> Animation
    { Animation() }
    public static func spring(_ spring: Spring, blendDuration: TimeInterval = 0) -> Animation { Animation() }
    public static func timingCurve(
        _ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, duration: TimeInterval = 0.35
    ) -> Animation { Animation() }
    public func delay(_ delay: TimeInterval) -> Animation { self }
    public func speed(_ speed: Double) -> Animation { self }
    public func repeatCount(_ count: Int, autoreverses: Bool = true) -> Animation { self }
    public func repeatForever(autoreverses: Bool = true) -> Animation { self }
}
public struct Spring: Hashable, Sendable {
    public init(duration: TimeInterval = 0.5, bounce: Double = 0) {}
    public static let smooth = Spring(), snappy = Spring(), bouncy = Spring()
}
public struct Transaction {
    public var animation: Animation?
    public var disablesAnimations = false
    public init() {}
    public init(animation: Animation?) { self.animation = animation }
}
public func withTransaction<Result>(_ transaction: Transaction, _ body: () throws -> Result) rethrows -> Result {
    try body()
}
public func withAnimation<Result>(_ animation: Animation? = .default, _ body: () throws -> Result) rethrows -> Result {
    try body()
}
public func withAnimation<Result>(
    _ animation: Animation? = .default, completionCriteria: AnimationCompletionCriteria = .logicallyComplete,
    _ body: () throws -> Result, completion: @escaping () -> Void
) rethrows -> Result { try body() }
public struct AnimationCompletionCriteria: Hashable, Sendable {
    public static let logicallyComplete = Self(), removed = Self()
}

@MainActor @preconcurrency public protocol Transition {}
public struct AnyTransition {
    public init(_ transition: some Transition) {}
    init() {}
    nonisolated(unsafe) public static let identity = AnyTransition(), opacity = AnyTransition(), scale = AnyTransition()
    nonisolated(unsafe) public static let slide = AnyTransition()
    public static func move(edge: Edge) -> AnyTransition { AnyTransition() }
    public static func push(from edge: Edge) -> AnyTransition { AnyTransition() }
    public static func offset(x: CGFloat = 0, y: CGFloat = 0) -> AnyTransition { AnyTransition() }
    public static func scale(scale: CGFloat, anchor: UnitPoint = .center) -> AnyTransition { AnyTransition() }
    public static func asymmetric(insertion: AnyTransition, removal: AnyTransition) -> AnyTransition { AnyTransition() }
    public static func modifier<E: ViewModifier>(active: E, identity: E) -> AnyTransition { AnyTransition() }
    public func combined(with other: AnyTransition) -> AnyTransition { self }
    public func animation(_ animation: Animation?) -> AnyTransition { self }
}

public protocol KeyframeTrackContent { associatedtype Value }
@resultBuilder public struct KeyframeTrackContentBuilder<Value> {
    public static func buildBlock<each K: KeyframeTrackContent>(_ content: repeat each K) -> KeyframeSteps<Value> {
        KeyframeSteps()
    }
    public static func buildArray(_ content: [some KeyframeTrackContent]) -> KeyframeSteps<Value> { KeyframeSteps() }
}
public struct KeyframeSteps<Value>: KeyframeTrackContent {}
public struct CubicKeyframe<Value: Animatable>: KeyframeTrackContent {
    public init(_ to: Value, duration: TimeInterval, startVelocity: Value? = nil, endVelocity: Value? = nil) {}
}
public struct LinearKeyframe<Value: Animatable>: KeyframeTrackContent {
    public init(_ to: Value, duration: TimeInterval) {}
}
public struct SpringKeyframe<Value: Animatable>: KeyframeTrackContent {
    public init(_ to: Value, duration: TimeInterval? = nil, spring: Spring = Spring()) {}
}
public struct MoveKeyframe<Value: Animatable>: KeyframeTrackContent { public init(_ to: Value) {} }
public protocol Keyframes<Value> { associatedtype Value }
public struct KeyframeTrack<Root, Value: Animatable>: Keyframes {
    public init(@KeyframeTrackContentBuilder<Value> content: () -> some KeyframeTrackContent) where Root == Value {}
    public init(
        _ keyPath: WritableKeyPath<Root, Value>,
        @KeyframeTrackContentBuilder<Value> content: () -> some KeyframeTrackContent
    ) {}
}
@resultBuilder public struct KeyframesBuilder<Value> {
    public static func buildExpression<K: KeyframeTrackContent>(_ content: K) -> K { content }
    public static func buildExpression<Track>(_ track: KeyframeTrack<Value, Track>) -> KeyframeTracks<Value> {
        KeyframeTracks()
    }
    public static func buildBlock(_ tracks: KeyframeTracks<Value>...) -> KeyframeTracks<Value> { KeyframeTracks() }
    public static func buildBlock<each K: KeyframeTrackContent>(_ content: repeat each K) -> KeyframeTracks<Value> {
        KeyframeTracks()
    }
}
public struct KeyframeTracks<Value>: Keyframes {}
extension Animatable { fileprivate typealias Me = Self }
extension View {
    public func keyframeAnimator<Value>(
        initialValue: Value, repeating: Bool = true,
        @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Value) -> some View,
        @KeyframesBuilder<Value> keyframes: @escaping (Value) -> some Keyframes
    ) -> some View { Modified(content(PlaceholderContentView(parts: [self]), initialValue)) }
    public func keyframeAnimator<Value>(
        initialValue: Value, trigger: some Equatable,
        @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Value) -> some View,
        @KeyframesBuilder<Value> keyframes: @escaping (Value) -> some Keyframes
    ) -> some View { Modified(content(PlaceholderContentView(parts: [self]), initialValue)) }
    public func phaseAnimator<Phase: Equatable>(
        _ phases: some Sequence<Phase>, trigger: some Equatable,
        @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Phase) -> some View,
        animation: @escaping (Phase) -> Animation? = { _ in .default }
    ) -> some View {
        Modified(Array(phases).first.map { content(PlaceholderContentView(parts: [self]), $0) })
    }
    public func phaseAnimator<Phase: Equatable>(
        _ phases: some Sequence<Phase>,
        @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Phase) -> some View,
        animation: @escaping (Phase) -> Animation? = { _ in .default }
    ) -> some View {
        Modified(Array(phases).first.map { content(PlaceholderContentView(parts: [self]), $0) })
    }
    nonisolated public func animation<V: Equatable>(_ animation: Animation?, value: V) -> some View { Modified(self) }
    nonisolated public func animation<V: View>(
        _ animation: Animation?, @ViewBuilder body: (PlaceholderContentView<Self>) -> V
    ) -> some View { Modified(body(PlaceholderContentView(parts: [self]))) }
    nonisolated public func transition(_ transition: AnyTransition) -> some View { Modified(self) }
    nonisolated public func transaction(_ transform: @escaping (inout Transaction) -> Void) -> some View {
        Modified(self)
    }
    nonisolated public func transaction(value: some Equatable, _ transform: @escaping (inout Transaction) -> Void)
        -> some View
    { Modified(self) }
    nonisolated public func contentTransition(_ transition: ContentTransition) -> some View { Modified(self) }
    nonisolated public func matchedGeometryEffect<ID: Hashable>(
        id: ID, in namespace: Namespace.ID, properties: MatchedGeometryProperties = .frame, anchor: UnitPoint = .center,
        isSource: Bool = true
    ) -> some View { Modified(self) }
    nonisolated public func matchedTransitionSource(id: some Hashable, in namespace: Namespace.ID) -> some View {
        Modified(self)
    }
    nonisolated public func navigationTransition(_ style: some NavigationTransition) -> some View { Modified(self) }
    nonisolated public func symbolEffect(
        _ effect: some IndefiniteSymbolEffect & SymbolEffect, options: SymbolEffectOptions = .default,
        isActive: Bool = true
    ) -> some View { Modified(self) }
    nonisolated public func symbolEffect(
        _ effect: some DiscreteSymbolEffect & SymbolEffect, options: SymbolEffectOptions = .default,
        value: some Equatable
    ) -> some View { Modified(self) }
}
public struct MatchedGeometryProperties: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let position = Self(rawValue: 1), size = Self(rawValue: 2), frame = Self(rawValue: 3)
}
public protocol NavigationTransition {}
public struct ZoomNavigationTransition: NavigationTransition, Sendable {}
public struct AutomaticNavigationTransition: NavigationTransition, Sendable {}
extension NavigationTransition where Self == ZoomNavigationTransition {
    public static func zoom(sourceID: some Hashable, in namespace: Namespace.ID) -> Self { Self() }
}
extension NavigationTransition where Self == AutomaticNavigationTransition {
    public static var automatic: Self { Self() }
}
public struct PlaceholderContentView<Value>: PrimitiveView { nonisolated(unsafe) public let parts: [any View] }
