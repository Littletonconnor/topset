public struct ScrollView<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(_ axes: Axis.Set = .vertical, @ViewBuilder content: () -> Content) { parts = [content()] }
}
@MainActor public struct ScrollViewProxy {
    public func scrollTo<ID: Hashable>(_ id: ID, anchor: UnitPoint? = nil) {}
}
public struct ScrollViewReader<Content: View>: PrimitiveView {
    nonisolated(unsafe) public let parts: [any View]
    public init(@ViewBuilder content: @escaping (ScrollViewProxy) -> Content) { parts = [content(ScrollViewProxy())] }
}
public struct List<SelectionValue, Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
}
extension List where SelectionValue == Never {
    nonisolated public init(@ViewBuilder content: () -> Content) { parts = [content()] }
    nonisolated public init<Data: RandomAccessCollection, RowContent: View>(
        _ data: Data, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ForEach<Data, Data.Element.ID, RowContent>, Data.Element: Identifiable {
        parts = [ForEach(data, content: rowContent)]
    }
    nonisolated public init<Data: RandomAccessCollection, ID: Hashable, RowContent: View>(
        _ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ForEach<Data, ID, RowContent> { parts = [ForEach(data, id: id, content: rowContent)] }
}
extension List where SelectionValue: Hashable {
    nonisolated public init(selection: Binding<SelectionValue?>?, @ViewBuilder content: () -> Content) {
        parts = [content()]
    }
    nonisolated public init(selection: Binding<Set<SelectionValue>>?, @ViewBuilder content: () -> Content) {
        parts = [content()]
    }
}
public struct Form<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
    nonisolated public init(@ViewBuilder content: () -> Content) { parts = [content()] }
}
public struct Section<Parent, Content, Footer> {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
}
extension Section: View, PrimitiveView where Parent: View, Content: View, Footer: View {
    public typealias Body = Never
    nonisolated public init(
        @ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent, @ViewBuilder footer: () -> Footer
    ) { parts = [content(), header(), footer()] }
}
extension Section where Parent == EmptyView, Content: View, Footer: View {
    nonisolated public init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        parts = [content(), footer()]
    }
}
extension Section where Parent: View, Content: View, Footer == EmptyView {
    nonisolated public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent) {
        parts = [content(), header()]
    }
}
extension Section where Parent == EmptyView, Content: View, Footer == EmptyView {
    nonisolated public init(@ViewBuilder content: () -> Content) { parts = [content()] }
}
extension Section where Parent == Text, Content: View, Footer == EmptyView {
    nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        parts = [Text(title), content()]
    }
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, @ViewBuilder content: () -> Content) {
        parts = [Text(title), content()]
    }
    nonisolated public init(_ title: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content)
    { parts = [Text(title), content()] }
}
public struct NavigationPath: Equatable {
    var elements: [AnyHashable] = []
    public var count: Int { elements.count }
    public var isEmpty: Bool { elements.isEmpty }
    public init() {}
    public init<S: Sequence>(_ elements: S) where S.Element: Hashable {
        self.elements = elements.map { AnyHashable($0) }
    }
    public mutating func append(_ value: some Hashable) { elements.append(AnyHashable(value)) }
    public mutating func removeLast(_ count: Int = 1) { elements.removeLast(count) }
}
public struct NavigationStack<Data, Root: View>: PrimitiveView {
    nonisolated(unsafe) let root: Root
    nonisolated(unsafe) let pushed: () -> [AnyHashable]
    /// Goes back until this many pages are left.
    nonisolated(unsafe) let back: (Int) -> Void
    nonisolated public init(@ViewBuilder root: () -> Root) where Data == NavigationPath {
        self.root = root()
        pushed = { [] }
        back = { _ in }
    }
    nonisolated public init(path: Binding<NavigationPath>, @ViewBuilder root: () -> Root) where Data == NavigationPath {
        self.root = root()
        pushed = { path.wrappedValue.elements }
        back = { left in path.wrappedValue.removeLast(max(0, path.wrappedValue.count - left)) }
    }
    nonisolated public init(path: Binding<Data>, @ViewBuilder root: () -> Root)
    where Data: MutableCollection & RandomAccessCollection & RangeReplaceableCollection, Data.Element: Hashable {
        self.root = root()
        pushed = { path.wrappedValue.map { AnyHashable($0) } }
        back = { left in path.wrappedValue.removeLast(max(0, path.wrappedValue.count - left)) }
    }
    public func read(by reader: ScreenReading, at place: String) {
        reader.read(root, pushing: pushed(), back: back, at: place)
    }
}
public struct NavigationLink<Label: View, Destination: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View]
    nonisolated(unsafe) private let page: ScreenReading.Page

    nonisolated private init(_ parts: [any View], opens page: ScreenReading.Page) {
        self.parts = parts
        self.page = page
    }
    nonisolated public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) {
        self.init([label()], opens: .view(destination()))
    }
    public func read(by reader: ScreenReading, at place: String) { reader.saw(link: parts, to: page, at: place) }
}
extension NavigationLink where Destination == Never {
    nonisolated public init<P: Hashable>(value: P?, @ViewBuilder label: () -> Label) {
        self.init([label()], opens: .value(value))
    }
    nonisolated public init<P: Hashable>(_ title: LocalizedStringKey, value: P?) where Label == Text {
        self.init([Text(title)], opens: .value(value))
    }
    @_disfavoredOverload nonisolated public init<P: Hashable>(_ title: some StringProtocol, value: P?)
    where Label == Text { self.init([Text(title)], opens: .value(value)) }
}
extension NavigationLink where Label == Text {
    nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder destination: () -> Destination) {
        self.init([Text(title)], opens: .view(destination()))
    }
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, @ViewBuilder destination: () -> Destination
    ) { self.init([Text(title)], opens: .view(destination())) }
}
public struct GlassEffectContainer<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) { parts = [content()] }
}
public struct TabRole: Hashable, Sendable { public static let search = TabRole() }
public protocol TabContent<TabValue> {
    associatedtype TabValue: Hashable
    var pages: [TabPage] { get }
}
public struct TabPage {
    let value: AnyHashable
    let parts: [any View]
}
public struct Tab<Value, Content, Label> { public let pages: [TabPage] }
extension Tab: TabContent where Value: Hashable {
    public typealias TabValue = Value
}
extension Tab where Value: Hashable, Content: View, Label == DefaultTabLabel {
    nonisolated public init(
        _ title: LocalizedStringKey, systemImage: String, value: Value, role: TabRole? = nil,
        @ViewBuilder content: () -> Content
    ) { pages = [TabPage(value: value, parts: [content()])] }
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, systemImage: String, value: Value, role: TabRole? = nil,
        @ViewBuilder content: () -> Content
    ) { pages = [TabPage(value: value, parts: [content()])] }
}
extension Tab where Value: Hashable, Content: View, Label: View {
    nonisolated public init(
        value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label
    ) { pages = [TabPage(value: value, parts: [content(), label()])] }
}
extension Tab where Value: Hashable, Content: View, Label == EmptyView {
    nonisolated public init(value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) {
        pages = [TabPage(value: value, parts: [content()])]
    }
}
public struct DefaultTabLabel: PrimitiveView {}
extension TabContent {
    nonisolated public func badge(_ count: Int) -> Self { self }
    nonisolated public func badge(_ label: Text?) -> Self { self }
    nonisolated public func accessibilityIdentifier(_ identifier: String) -> Self { self }
}
@resultBuilder public struct TabContentBuilder<Value: Hashable> {
    public static func buildExpression<C: TabContent>(_ content: C) -> C where C.TabValue == Value { content }
    public static func buildBlock<each C: TabContent>(_ content: repeat each C) -> Tabs<Value> {
        var pages: [TabPage] = []
        repeat pages.append(contentsOf: (each content).pages)
        return Tabs(pages: pages)
    }
    public static func buildIf(_ content: (some TabContent)?) -> Tabs<Value> { Tabs(pages: content?.pages ?? []) }
}
public struct Tabs<Value: Hashable>: TabContent {
    public typealias TabValue = Value
    public let pages: [TabPage]
}
public struct TabView<SelectionValue, Content>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init<C: TabContent>(
        selection: Binding<SelectionValue>, @TabContentBuilder<SelectionValue> content: () -> C
    )
    where Content == Tabs<SelectionValue>, C.TabValue == SelectionValue, SelectionValue: Hashable {
        let shown = AnyHashable(selection.wrappedValue)
        parts = content().pages.filter { $0.value == shown }.flatMap(\.parts)
    }
    nonisolated public init(selection: Binding<SelectionValue>?, @ViewBuilder content: () -> Content)
    where Content: View, SelectionValue: Hashable { parts = [content()] }
}
extension TabView where SelectionValue == Never, Content: View {
    nonisolated public init(@ViewBuilder content: () -> Content) { parts = [content()] }
}
extension TabView where SelectionValue == Never {
    nonisolated public init<C: TabContent>(@TabContentBuilder<Never> content: () -> C)
    where Content == Tabs<Never>, C.TabValue == Never { parts = content().pages.flatMap(\.parts) }
}
public struct DisclosureGroup<Label: View, Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(@ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) {
        parts = [content(), label()]
    }
    nonisolated public init(
        isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label
    ) { parts = [content(), label()] }
}
extension DisclosureGroup where Label == Text {
    nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder content: @escaping () -> Content) {
        parts = [Text(title), content()]
    }
    nonisolated public init(
        _ title: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content
    ) { parts = [Text(title), content()] }
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content
    ) { parts = [Text(title), content()] }
}
public struct ControlGroup<Content: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(@ViewBuilder content: () -> Content) { parts = [content()] }
}
public struct ContentUnavailableView<Label: View, Description: View, Actions: View>: PrimitiveView {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(
        @ViewBuilder label: () -> Label, @ViewBuilder description: () -> Description = { EmptyView() },
        @ViewBuilder actions: () -> Actions = { EmptyView() }
    ) { parts = [label(), description(), actions()] }
}
extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView {
    nonisolated public init(_ title: LocalizedStringKey, systemImage: String, description: Text? = nil) {
        parts = [Text(title)]
    }
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, systemImage: String, description: Text? = nil
    ) { parts = [Text(title)] }
}
public struct LabeledContent<Label, Content> {
    nonisolated(unsafe) public private(set) var parts: [any View] = []
}
extension LabeledContent: View, PrimitiveView where Label: View, Content: View {
    public typealias Body = Never
    nonisolated public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {
        parts = [content(), label()]
    }
}
extension LabeledContent where Label == Text, Content: View {
    nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        parts = [Text(title), content()]
    }
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, @ViewBuilder content: () -> Content) {
        parts = [Text(title), content()]
    }
}
extension LabeledContent where Label == Text, Content == Text {
    @_disfavoredOverload nonisolated public init(_ title: LocalizedStringKey, value: some StringProtocol) {
        parts = [Text(title), Text(verbatim: String(value))]
    }
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, value: some StringProtocol) {
        parts = [Text(title), Text(verbatim: String(value))]
    }
    nonisolated public init<F: FormatStyle>(_ title: LocalizedStringKey, value: F.FormatInput, format: F)
    where F.FormatInput: Equatable, F.FormatOutput == String { parts = [Text(title)] }
}
public struct SearchUnavailableContent {
    public struct Label: PrimitiveView {}
    public struct Description: PrimitiveView {}
    public struct Actions: PrimitiveView {}
}
extension ContentUnavailableView
where
    Label == SearchUnavailableContent.Label, Description == SearchUnavailableContent.Description,
    Actions == SearchUnavailableContent.Actions
{
    @MainActor public static var search: Self { search(text: "") }
    @MainActor public static func search(text: String) -> Self {
        Self(label: { Label() }, description: { Description() }, actions: { Actions() })
    }
}
public protocol ControlGroupStyle {}
public struct BasicControlGroupStyle: ControlGroupStyle, Sendable {}
extension ControlGroupStyle where Self == BasicControlGroupStyle {
    public static var automatic: Self { Self() }
    public static var menu: Self { Self() }
    public static var compactMenu: Self { Self() }
    public static var palette: Self { Self() }
    public static var navigation: Self { Self() }
}
extension View {
    nonisolated public func controlGroupStyle(_ style: some ControlGroupStyle) -> some View { Modified(self) }
}
