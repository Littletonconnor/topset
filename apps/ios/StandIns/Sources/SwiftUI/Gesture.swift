@MainActor @preconcurrency public protocol Gesture<Value> {
    associatedtype Value
}
public struct GestureMask: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let none = Self([]), gesture = Self(rawValue: 1), subviews = Self(rawValue: 2),
        all = Self(rawValue: 3)
}
public struct AnyGesture<Value>: Gesture { public init(_ gesture: some Gesture<Value>) {} }
extension Optional: Gesture where Wrapped: Gesture { public typealias Value = Wrapped.Value }
public struct ObservedGesture<Value>: Gesture { nonisolated init() {} }
extension Gesture {
    public func onEnded(_ action: @escaping (Value) -> Void) -> ObservedGesture<Value> { ObservedGesture() }
    public func onChanged(_ action: @escaping (Value) -> Void) -> ObservedGesture<Value> { ObservedGesture() }
    public func updating<State>(
        _ state: GestureState<State>, body: @escaping (Value, inout State, inout Transaction) -> Void
    ) -> ObservedGesture<Value> { ObservedGesture() }
    public func simultaneously<Other: Gesture>(with other: Other) -> ObservedGesture<
        (first: Value?, second: Other.Value?)
    > { ObservedGesture() }
    public func sequenced<Other: Gesture>(before other: Other) -> ObservedGesture<SequenceValue<Value, Other.Value>> {
        ObservedGesture()
    }
}
public enum SequenceValue<First, Second> {
    case first(First)
    case second(First, Second?)
}
public struct DragGesture: Gesture {
    public struct Value: Equatable, Sendable {
        public var time: Date
        public var location: CGPoint
        public var startLocation: CGPoint
        public var translation: CGSize
        public var velocity: CGSize
        public var predictedEndLocation: CGPoint
        public var predictedEndTranslation: CGSize
    }
    nonisolated public init(minimumDistance: CGFloat = 10, coordinateSpace: some CoordinateSpaceProtocol = .local) {}
}
public struct TapGesture: Gesture {
    public typealias Value = Void
    nonisolated public init(count: Int = 1) {}
}
public struct SpatialTapGesture: Gesture {
    public struct Value: Equatable, Sendable { public var location: CGPoint }
    nonisolated public init(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol = .local) {}
}
public struct LongPressGesture: Gesture {
    public typealias Value = Bool
    nonisolated public init(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10) {}
}
public struct MagnifyGesture: Gesture {
    public struct Value: Equatable, Sendable { public var magnification: CGFloat }
    nonisolated public init(minimumScaleDelta: CGFloat = 0.01) {}
}
@MainActor @preconcurrency public protocol UIGestureRecognizerRepresentable: Gesture where Value == Void {
    associatedtype UIGestureRecognizerType: UIGestureRecognizer
    associatedtype Coordinator = Void
    typealias Context = UIGestureRecognizerRepresentableContext<Self>
    typealias CoordinateSpaceConverter = UIGestureRecognizerRepresentableCoordinateSpaceConverter
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator
    func makeUIGestureRecognizer(context: Context) -> UIGestureRecognizerType
    func updateUIGestureRecognizer(_ recognizer: UIGestureRecognizerType, context: Context)
    func handleUIGestureRecognizerAction(_ recognizer: UIGestureRecognizerType, context: Context)
}
extension UIGestureRecognizerRepresentable {
    public func updateUIGestureRecognizer(_ recognizer: UIGestureRecognizerType, context: Context) {}
    public func handleUIGestureRecognizerAction(_ recognizer: UIGestureRecognizerType, context: Context) {}
}
extension UIGestureRecognizerRepresentable where Coordinator == Void {
    public func makeCoordinator(converter: CoordinateSpaceConverter) {}
}
public struct UIGestureRecognizerRepresentableContext<R: UIGestureRecognizerRepresentable> {
    public let coordinator: R.Coordinator
    public let converter: UIGestureRecognizerRepresentableCoordinateSpaceConverter
}
@MainActor public struct UIGestureRecognizerRepresentableCoordinateSpaceConverter {
    public var localLocation: CGPoint { .zero }
    public var localTranslation: CGPoint? { nil }
    public var localVelocity: CGPoint? { nil }
}
extension View {
    nonisolated public func gesture<T: Gesture>(_ gesture: T, including mask: GestureMask = .all) -> some View {
        Modified(self)
    }
    nonisolated public func gesture<T: Gesture>(_ gesture: T, isEnabled: Bool) -> some View { Modified(self) }
    nonisolated public func simultaneousGesture<T: Gesture>(_ gesture: T, including mask: GestureMask = .all)
        -> some View
    { Modified(self) }
    nonisolated public func highPriorityGesture<T: Gesture>(_ gesture: T, including mask: GestureMask = .all)
        -> some View
    { Modified(self) }
    nonisolated public func onTapGesture(count: Int = 1, perform action: @escaping () -> Void) -> some View {
        Modified(self, .taps(action))
    }
    nonisolated public func onTapGesture(
        count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol = .local,
        perform action: @escaping (CGPoint) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func onLongPressGesture(
        minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10, perform action: @escaping () -> Void,
        onPressingChanged: ((Bool) -> Void)? = nil
    ) -> some View { Modified(self) }
}
