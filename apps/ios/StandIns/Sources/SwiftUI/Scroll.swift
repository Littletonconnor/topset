public struct ScrollGeometry: Equatable, Sendable {
    public var contentOffset: CGPoint
    public var contentSize: CGSize
    public var contentInsets: EdgeInsets
    public var containerSize: CGSize
    public var visibleRect: CGRect { CGRect(origin: contentOffset, size: containerSize) }
    public var bounds: CGRect { visibleRect }
    public init(contentOffset: CGPoint, contentSize: CGSize, contentInsets: EdgeInsets, containerSize: CGSize) {
        self.contentOffset = contentOffset
        self.contentSize = contentSize
        self.contentInsets = contentInsets
        self.containerSize = containerSize
    }
}
public enum ScrollPhase: Equatable, Sendable {
    case idle, tracking, interacting, decelerating, animating
    public var isScrolling: Bool { self != .idle }
}
public struct ScrollPhaseChangeContext { public let geometry: ScrollGeometry }
public struct ScrollPosition: Equatable, Sendable {
    public init(idType: (some Hashable & Sendable).Type) {}
    public init(id: some Hashable & Sendable, anchor: UnitPoint? = nil) {}
    public init(edge: Edge) {}
    public init() {}
    public mutating func scrollTo(id: some Hashable & Sendable, anchor: UnitPoint? = nil) {}
    public mutating func scrollTo(edge: Edge) {}
    public mutating func scrollTo(x: CGFloat, y: CGFloat) {}
    public mutating func scrollTo(y: CGFloat) {}
    public func viewID<T: Hashable & Sendable>(type: T.Type) -> T? { nil }
    public var isPositionedByUser: Bool { false }
}
public struct ScrollBounceBehavior: Sendable {
    public static let automatic = Self(), always = Self(), basedOnSize = Self()
}
public struct ScrollIndicatorVisibility: Sendable {
    public static let automatic = Self(), visible = Self(), hidden = Self(), never = Self()
}
public struct ScrollDismissesKeyboardMode: Sendable {
    public static let automatic = Self(), immediately = Self(), interactively = Self(), never = Self()
}
public struct ScrollEdgeEffectStyle: Hashable, Sendable {
    public static let automatic = Self(), hard = Self(), soft = Self()
}
public struct ScrollAnchorRole: Hashable, Sendable {
    public static let initialOffset = Self(), sizeChanges = Self(), alignment = Self()
}
public protocol ScrollTargetBehavior {
    typealias TargetContext = ScrollTargetBehaviorContext
    func updateTarget(_ target: inout ScrollTarget, context: TargetContext)
}
extension ScrollTargetBehavior { public func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {} }
public struct ScrollTarget: Sendable {
    public var rect: CGRect
    public var anchor: UnitPoint?
}
public struct ScrollTargetBehaviorContext {
    public var originalTarget: ScrollTarget { ScrollTarget(rect: .zero, anchor: nil) }
    public var velocity: CGVector { .zero }
    public var contentSize: CGSize { .zero }
    public var containerSize: CGSize { .zero }
    public var axes: Axis.Set { [] }
}
public struct PagingScrollTargetBehavior: ScrollTargetBehavior, Sendable {}
public struct ViewAlignedScrollTargetBehavior: ScrollTargetBehavior, Sendable {
    public struct LimitBehavior: Sendable {
        public static let automatic = Self(), always = Self(), never = Self(), alwaysByOne = Self()
    }
}
extension ScrollTargetBehavior where Self == PagingScrollTargetBehavior { public static var paging: Self { Self() } }
extension ScrollTargetBehavior where Self == ViewAlignedScrollTargetBehavior {
    public static var viewAligned: Self { Self() }
    public static func viewAligned(limitBehavior: ViewAlignedScrollTargetBehavior.LimitBehavior) -> Self { Self() }
}
public struct ContentMarginPlacement: Sendable {
    public static let automatic = Self(), scrollContent = Self(), scrollIndicators = Self()
}
extension View {
    nonisolated public func scrollPosition(_ position: Binding<ScrollPosition>, anchor: UnitPoint? = nil) -> some View {
        Modified(self)
    }
    nonisolated public func scrollPosition(id: Binding<(some Hashable)?>, anchor: UnitPoint? = nil) -> some View {
        Modified(self)
    }
    nonisolated public func scrollTargetLayout(isEnabled: Bool = true) -> some View { Modified(self) }
    nonisolated public func scrollTargetBehavior(_ behavior: some ScrollTargetBehavior) -> some View { Modified(self) }
    nonisolated public func scrollDisabled(_ disabled: Bool) -> some View { Modified(self) }
    nonisolated public func scrollClipDisabled(_ disabled: Bool = true) -> some View { Modified(self) }
    nonisolated public func scrollIndicators(
        _ visibility: ScrollIndicatorVisibility, axes: Axis.Set = [.vertical, .horizontal]
    ) -> some View { Modified(self) }
    nonisolated public func scrollBounceBehavior(_ behavior: ScrollBounceBehavior, axes: Axis.Set = [.vertical])
        -> some View
    { Modified(self) }
    nonisolated public func scrollContentBackground(_ visibility: Visibility) -> some View { Modified(self) }
    nonisolated public func scrollDismissesKeyboard(_ mode: ScrollDismissesKeyboardMode) -> some View { Modified(self) }
    nonisolated public func scrollEdgeEffectStyle(_ style: ScrollEdgeEffectStyle?, for edges: Edge.Set) -> some View {
        Modified(self)
    }
    nonisolated public func scrollEdgeEffectHidden(_ hidden: Bool = true, for edges: Edge.Set = .all) -> some View {
        Modified(self)
    }
    nonisolated public func defaultScrollAnchor(_ anchor: UnitPoint?) -> some View { Modified(self) }
    nonisolated public func defaultScrollAnchor(_ anchor: UnitPoint?, for role: ScrollAnchorRole) -> some View {
        Modified(self)
    }
    nonisolated public func contentMargins(
        _ edges: Edge.Set = .all, _ length: CGFloat?, for placement: ContentMarginPlacement = .automatic
    ) -> some View { Modified(self) }
    nonisolated public func contentMargins(_ length: CGFloat, for placement: ContentMarginPlacement = .automatic)
        -> some View
    { Modified(self) }
    nonisolated public func onScrollGeometryChange<T: Equatable>(
        for type: T.Type, of transform: @escaping (ScrollGeometry) -> T, action: @escaping (T, T) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func onScrollPhaseChange(_ action: @escaping (ScrollPhase, ScrollPhase) -> Void) -> some View {
        Modified(self)
    }
    nonisolated public func onScrollPhaseChange(
        _ action: @escaping (ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func onScrollVisibilityChange(threshold: Double = 0.5, _ action: @escaping (Bool) -> Void)
        -> some View
    { Modified(self) }
    nonisolated public func onScrollTargetVisibilityChange<ID: Hashable>(
        idType: ID.Type, threshold: Double = 0.5, _ action: @escaping ([ID]) -> Void
    ) -> some View { Modified(self) }
    nonisolated public func scrollTransition(
        _ configuration: ScrollTransitionConfiguration = .interactive, axis: Axis? = nil,
        transition: @escaping @Sendable (EmptyVisualEffect, ScrollTransitionPhase) -> some VisualEffect
    ) -> some View { Modified(self) }
    nonisolated public func listStyle<S: ListStyle>(_ style: S) -> some View { Modified(self) }
    nonisolated public func listRowInsets(_ insets: EdgeInsets?) -> some View { Modified(self) }
    nonisolated public func listRowInsets(_ edges: Edge.Set = .all, _ length: CGFloat?) -> some View { Modified(self) }
    nonisolated public func listRowBackground<V: View>(_ view: V?) -> some View { Modified(self) }
    nonisolated public func listRowSeparator(_ visibility: Visibility, edges: VerticalEdge.Set = .all) -> some View {
        Modified(self)
    }
    nonisolated public func listRowSeparatorTint(_ color: Color?, edges: VerticalEdge.Set = .all) -> some View {
        Modified(self)
    }
    nonisolated public func listRowSpacing(_ spacing: CGFloat?) -> some View { Modified(self) }
    nonisolated public func listSectionSpacing(_ spacing: ListSectionSpacing) -> some View { Modified(self) }
    nonisolated public func listSectionSpacing(_ spacing: CGFloat) -> some View { Modified(self) }
    nonisolated public func listSectionSeparator(_ visibility: Visibility, edges: VerticalEdge.Set = .all) -> some View
    { Modified(self) }
    nonisolated public func listSectionMargins(_ edges: Edge.Set = .all, _ length: CGFloat?) -> some View {
        Modified(self)
    }
    nonisolated public func headerProminence(_ prominence: Prominence) -> some View { Modified(self) }
    nonisolated public func deleteDisabled(_ isDisabled: Bool) -> some View { Modified(self) }
    nonisolated public func moveDisabled(_ isDisabled: Bool) -> some View { Modified(self) }
}
public enum Prominence: Sendable { case standard, increased }
public struct ListSectionSpacing: Sendable {
    public static let `default` = Self(), compact = Self()
    public static func custom(_ spacing: CGFloat) -> Self { Self() }
}
public struct ScrollTransitionConfiguration: Sendable {
    public static let interactive = Self(), animated = Self(), identity = Self()
}
public enum ScrollTransitionPhase: Sendable {
    case topLeading, identity, bottomTrailing
    public var isIdentity: Bool { self == .identity }
    public var value: Double { 0 }
}
