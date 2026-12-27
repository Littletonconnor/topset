public struct ProposedViewSize: Equatable, Sendable {
    public var width: CGFloat?
    public var height: CGFloat?
    public init(width: CGFloat?, height: CGFloat?) {
        self.width = width
        self.height = height
    }
    public init(_ size: CGSize) { self.init(width: size.width, height: size.height) }
    public static let zero = Self(width: 0, height: 0), unspecified = Self(width: nil, height: nil)
    public static let infinity = Self(width: .infinity, height: .infinity)
    public func replacingUnspecifiedDimensions(by size: CGSize = CGSize(width: 10, height: 10)) -> CGSize {
        CGSize(width: width ?? size.width, height: height ?? size.height)
    }
}
public struct ViewSpacing: Sendable {
    public init() {}
    public func distance(to next: ViewSpacing, along axis: Axis) -> CGFloat { 0 }
}
public protocol LayoutValueKey {
    associatedtype Value
    static var defaultValue: Value { get }
}
public struct LayoutSubview: Equatable, Sendable {
    public var priority: Double { 0 }
    public var spacing: ViewSpacing { ViewSpacing() }
    public subscript<K: LayoutValueKey>(key: K.Type) -> K.Value { K.defaultValue }
    public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { .zero }
    public func dimensions(in proposal: ProposedViewSize) -> ViewDimensions { ViewDimensions(width: 0, height: 0) }
    public func place(at position: CGPoint, anchor: UnitPoint = .topLeading, proposal: ProposedViewSize) {}
}
public struct LayoutSubviews: RandomAccessCollection, Equatable, Sendable {
    public var startIndex: Int { 0 }
    public var endIndex: Int { 0 }
    public subscript(index: Int) -> LayoutSubview { LayoutSubview() }
}
public protocol Layout: Animatable {
    associatedtype Cache = Void
    typealias Subviews = LayoutSubviews
    func makeCache(subviews: Subviews) -> Cache
    func updateCache(_ cache: inout Cache, subviews: Subviews)
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache)
}
extension Layout {
    public func updateCache(_ cache: inout Cache, subviews: Subviews) {}
    @MainActor public func callAsFunction(@ViewBuilder _ content: () -> some View) -> some View { Modified(content()) }
}
extension Layout where Cache == Void { public func makeCache(subviews: Subviews) {} }
public protocol BuiltInLayout: Layout where Cache == Void {}
extension BuiltInLayout {
    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize { .zero }
    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {}
}
public struct AnyLayout: BuiltInLayout, Sendable { public init(_ layout: some Layout) {} }
public struct HStackLayout: BuiltInLayout, Sendable {
    public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil) {}
}
public struct VStackLayout: BuiltInLayout, Sendable {
    public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil) {}
}
public struct ZStackLayout: BuiltInLayout, Sendable { public init(alignment: Alignment = .center) {} }
public struct GridLayout: BuiltInLayout, Sendable {
    public init(alignment: Alignment = .center, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) {}
}

public struct HStack<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content
    ) { parts = [content()] }
}
public struct VStack<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content
    ) { parts = [content()] }
}
public struct ZStack<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(alignment: Alignment = .center, @ViewBuilder content: () -> Content) { parts = [content()] }
}
public struct PinnedScrollableViews: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let sectionHeaders = Self(rawValue: 1), sectionFooters = Self(rawValue: 2)
}
public struct LazyVStack<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [],
        @ViewBuilder content: () -> Content
    ) { parts = [content()] }
}
public struct LazyHStack<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [],
        @ViewBuilder content: () -> Content
    ) { parts = [content()] }
    public func read(by reader: ScreenReading, at place: String) { reader.read(pages: parts, at: place) }
}
public struct GridItem: Sendable {
    public enum Size: Sendable {
        case fixed(CGFloat)
        case flexible(minimum: CGFloat = 10, maximum: CGFloat = .infinity)
        case adaptive(minimum: CGFloat, maximum: CGFloat = .infinity)
    }
    public init(_ size: Size = .flexible(), spacing: CGFloat? = nil, alignment: Alignment? = nil) {}
}
public struct LazyVGrid<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        columns: [GridItem], alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content
    ) { parts = [content()] }
}
public struct LazyHGrid<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        rows: [GridItem], alignment: VerticalAlignment = .center, spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content
    ) { parts = [content()] }
}
public struct Grid<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        alignment: Alignment = .center, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) { parts = [content()] }
}
public struct GridRow<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(alignment: VerticalAlignment? = nil, @ViewBuilder content: () -> Content) {
        parts = [content()]
    }
}
public struct ViewThatFits<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(in axes: Axis.Set = [.horizontal, .vertical], @ViewBuilder content: () -> Content) {
        parts = [content()]
    }
}
public struct Spacer: PrimitiveView, Sendable { nonisolated public init(minLength: CGFloat? = nil) {} }
public struct Divider: PrimitiveView, Sendable { nonisolated public init() {} }
public struct Group<Content> {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
}
extension Group: View, PrimitiveView where Content: View {
    public typealias Body = Never
    nonisolated public init(@ViewBuilder content: () -> Content) { parts = [content()] }
}
public protocol DynamicViewContent: View {
    associatedtype Data: Collection
}
public struct ForEach<Data: RandomAccessCollection, ID: Hashable, Content> {
    /// The first rows, as a list draws only those on screen.
    nonisolated(unsafe) let rows: () -> [(id: AnyHashable, view: any View)]
    nonisolated static var drawn: Int { 40 }
}
extension ForEach: View, PrimitiveView, DynamicViewContent where Content: View {
    public typealias Body = Never
    nonisolated public init(_ data: Data, @ViewBuilder content: @escaping (Data.Element) -> Content)
    where ID == Data.Element.ID, Data.Element: Identifiable {
        rows = { data.prefix(Self.drawn).map { ($0.id, content($0)) } }
    }
    public func read(by reader: ScreenReading, at place: String) {
        var seen: Set<AnyHashable> = []
        for row in reader.onScreen(rows()) {
            if !seen.insert(row.id).inserted { reader.saw(twin: row.id) }
            reader.read([row.view], at: "\(place)[\(row.id)]")
        }
    }
    nonisolated public init(
        _ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder content: @escaping (Data.Element) -> Content
    ) { rows = { data.prefix(Self.drawn).map { ($0[keyPath: id], content($0)) } } }
    nonisolated public init<C>(_ data: Binding<C>, @ViewBuilder content: @escaping (Binding<C.Element>) -> Content)
    where
        Data == LazyMapSequence<C.Indices, (C.Index, ID)>, ID == C.Element.ID,
        C: MutableCollection & RandomAccessCollection, C.Element: Identifiable, C.Index: Hashable
    { rows = { data.wrappedValue.indices.prefix(Self.drawn).map { (data.wrappedValue[$0].id, content(data[$0])) } } }
    nonisolated public init(_ data: Range<Int>, @ViewBuilder content: @escaping (Int) -> Content)
    where Data == Range<Int>, ID == Int { rows = { data.prefix(Self.drawn).map { ($0, content($0)) } } }
}
extension DynamicViewContent {
    nonisolated public func onDelete(perform action: ((IndexSet) -> Void)?) -> some DynamicViewContent { self }
    nonisolated public func onMove(perform action: ((IndexSet, Int) -> Void)?) -> some DynamicViewContent { self }
}
extension MutableCollection {
    public mutating func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moved = source.map { self[index(startIndex, offsetBy: $0)] }
        var kept = enumerated().filter { !source.contains($0.offset) }.map(\.element)
        kept.insert(contentsOf: moved, at: destination - source.count { $0 < destination })
        for (place, element) in zip(indices, kept) { self[place] = element }
    }
}
extension RangeReplaceableCollection where Self: MutableCollection {
    public mutating func remove(atOffsets offsets: IndexSet) {
        let kept = enumerated().filter { !offsets.contains($0.offset) }.map(\.element)
        replaceSubrange(startIndex..<endIndex, with: kept)
    }
}
extension ForEach { nonisolated public init(standIn: Void) { rows = { [] } } }

nonisolated public struct Subview: PrimitiveView, Identifiable {
    public struct ID: Hashable, Sendable {}
    public let id = ID()
}
nonisolated public struct SubviewsCollection: RandomAccessCollection, PrimitiveView {
    public var startIndex: Int { 0 }
    public var endIndex: Int { 0 }
    public subscript(index: Int) -> Subview { Subview() }
}
extension Group where Content: View {
    public init<Base: View, Result: View>(
        subviews view: Base, @ViewBuilder transform: @escaping (SubviewsCollection) -> Result
    )
    where Content == Modified<Result> { self.init(standIn: [view]) }
}
extension Group { nonisolated init(standIn parts: [any View]) { self.parts = parts } }
