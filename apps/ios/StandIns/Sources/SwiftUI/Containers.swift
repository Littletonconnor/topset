public struct ScrollView<Content: View>: PrimitiveView {
    nonisolated public init(_ axes: Axis.Set = .vertical, @ViewBuilder content: () -> Content) {}
}
@MainActor public struct ScrollViewProxy {
    public func scrollTo<ID: Hashable>(_ id: ID, anchor: UnitPoint? = nil) {}
}
public struct ScrollViewReader<Content: View>: PrimitiveView {
    nonisolated public init(@ViewBuilder content: @escaping (ScrollViewProxy) -> Content) {}
}
public struct List<SelectionValue, Content: View>: PrimitiveView {}
extension List where SelectionValue == Never {
    nonisolated public init(@ViewBuilder content: () -> Content) {}
    nonisolated public init<Data: RandomAccessCollection, RowContent: View>(
        _ data: Data, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ForEach<Data, Data.Element.ID, RowContent>, Data.Element: Identifiable {}
    nonisolated public init<Data: RandomAccessCollection, ID: Hashable, RowContent: View>(
        _ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ForEach<Data, ID, RowContent> {}
}
extension List where SelectionValue: Hashable {
    nonisolated public init(selection: Binding<SelectionValue?>?, @ViewBuilder content: () -> Content) {}
    nonisolated public init(selection: Binding<Set<SelectionValue>>?, @ViewBuilder content: () -> Content) {}
}
public struct Form<Content: View>: PrimitiveView { nonisolated public init(@ViewBuilder content: () -> Content) {} }
public struct Section<Parent, Content, Footer> {}
extension Section: View, PrimitiveView where Parent: View, Content: View, Footer: View {
    public typealias Body = Never
    nonisolated public init(
        @ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent, @ViewBuilder footer: () -> Footer
    ) {}
}
extension Section where Parent == EmptyView, Content: View, Footer: View {
    nonisolated public init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {}
}
extension Section where Parent: View, Content: View, Footer == EmptyView {
    nonisolated public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent) {}
}
extension Section where Parent == EmptyView, Content: View, Footer == EmptyView {
    nonisolated public init(@ViewBuilder content: () -> Content) {}
}
extension Section where Parent == Text, Content: View, Footer == EmptyView {
    nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {}
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, @ViewBuilder content: () -> Content) {}
    nonisolated public init(_ title: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content)
    {}
}
public struct NavigationPath: Equatable {
    public var count: Int { 0 }
    public var isEmpty: Bool { true }
    public init() {}
    public init<S: Sequence>(_ elements: S) where S.Element: Hashable {}
    public mutating func append(_ value: some Hashable) {}
    public mutating func removeLast(_ count: Int = 1) {}
}
public struct NavigationStack<Data, Root: View>: PrimitiveView {
    nonisolated public init(@ViewBuilder root: () -> Root) where Data == NavigationPath {}
    nonisolated public init(path: Binding<NavigationPath>, @ViewBuilder root: () -> Root) where Data == NavigationPath {
    }
    nonisolated public init(path: Binding<Data>, @ViewBuilder root: () -> Root)
    where Data: MutableCollection & RandomAccessCollection & RangeReplaceableCollection, Data.Element: Hashable {}
}
public struct NavigationLink<Label: View, Destination: View>: PrimitiveView {
    nonisolated public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) {}
}
extension NavigationLink where Destination == Never {
    nonisolated public init<P: Hashable>(value: P?, @ViewBuilder label: () -> Label) {}
    nonisolated public init<P: Hashable>(_ title: LocalizedStringKey, value: P?) where Label == Text {}
    @_disfavoredOverload nonisolated public init<P: Hashable>(_ title: some StringProtocol, value: P?)
    where Label == Text {}
}
extension NavigationLink where Label == Text {
    nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder destination: () -> Destination) {}
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, @ViewBuilder destination: () -> Destination
    ) {}
}
public struct GlassEffectContainer<Content: View>: PrimitiveView {
    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
}
public struct TabRole: Hashable, Sendable { public static let search = TabRole() }
public protocol TabContent<TabValue> { associatedtype TabValue: Hashable }
public struct Tab<Value, Content, Label> {}
extension Tab: TabContent where Value: Hashable {
    public typealias TabValue = Value
}
extension Tab where Value: Hashable, Content: View, Label == DefaultTabLabel {
    nonisolated public init(
        _ title: LocalizedStringKey, systemImage: String, value: Value, role: TabRole? = nil,
        @ViewBuilder content: () -> Content
    ) {}
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, systemImage: String, value: Value, role: TabRole? = nil,
        @ViewBuilder content: () -> Content
    ) {}
}
extension Tab where Value: Hashable, Content: View, Label: View {
    nonisolated public init(
        value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label
    ) {}
}
extension Tab where Value: Hashable, Content: View, Label == EmptyView {
    nonisolated public init(value: Value, role: TabRole? = nil, @ViewBuilder content: () -> Content) {}
}
public struct DefaultTabLabel: PrimitiveView {}
extension TabContent {
    nonisolated public func badge(_ count: Int) -> Self { self }
    nonisolated public func badge(_ label: Text?) -> Self { self }
    nonisolated public func accessibilityIdentifier(_ identifier: String) -> Self { self }
}
@resultBuilder public struct TabContentBuilder<Value: Hashable> {
    public static func buildExpression<C: TabContent>(_ content: C) -> C where C.TabValue == Value { content }
    public static func buildBlock<each C: TabContent>(_ content: repeat each C) -> Tabs<Value> { Tabs() }
    public static func buildIf(_ content: (some TabContent)?) -> Tabs<Value> { Tabs() }
}
public struct Tabs<Value: Hashable>: TabContent { public typealias TabValue = Value }
public struct TabView<SelectionValue, Content>: PrimitiveView {
    nonisolated public init<C: TabContent>(
        selection: Binding<SelectionValue>, @TabContentBuilder<SelectionValue> content: () -> C
    )
    where Content == Tabs<SelectionValue>, C.TabValue == SelectionValue, SelectionValue: Hashable {}
    nonisolated public init(selection: Binding<SelectionValue>?, @ViewBuilder content: () -> Content)
    where Content: View, SelectionValue: Hashable {}
}
extension TabView where SelectionValue == Never, Content: View {
    nonisolated public init(@ViewBuilder content: () -> Content) {}
}
extension TabView where SelectionValue == Never {
    nonisolated public init<C: TabContent>(@TabContentBuilder<Never> content: () -> C)
    where Content == Tabs<Never>, C.TabValue == Never {}
}
public struct DisclosureGroup<Label: View, Content: View>: PrimitiveView {
    nonisolated public init(@ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) {}
    nonisolated public init(
        isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label
    ) {}
}
extension DisclosureGroup where Label == Text {
    nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder content: @escaping () -> Content) {}
    nonisolated public init(
        _ title: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content
    ) {}
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content
    ) {}
}
public struct ControlGroup<Content: View>: PrimitiveView {
    nonisolated public init(@ViewBuilder content: () -> Content) {}
}
public struct ContentUnavailableView<Label: View, Description: View, Actions: View>: PrimitiveView {
    nonisolated public init(
        @ViewBuilder label: () -> Label, @ViewBuilder description: () -> Description = { EmptyView() },
        @ViewBuilder actions: () -> Actions = { EmptyView() }
    ) {}
}
extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView {
    nonisolated public init(_ title: LocalizedStringKey, systemImage: String, description: Text? = nil) {}
    @_disfavoredOverload nonisolated public init(
        _ title: some StringProtocol, systemImage: String, description: Text? = nil
    ) {}
}
public struct LabeledContent<Label, Content> {}
extension LabeledContent: View, PrimitiveView where Label: View, Content: View {
    public typealias Body = Never
    nonisolated public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {}
}
extension LabeledContent where Label == Text, Content: View {
    nonisolated public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {}
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, @ViewBuilder content: () -> Content) {}
}
extension LabeledContent where Label == Text, Content == Text {
    @_disfavoredOverload nonisolated public init(_ title: LocalizedStringKey, value: some StringProtocol) {}
    @_disfavoredOverload nonisolated public init(_ title: some StringProtocol, value: some StringProtocol) {}
    nonisolated public init<F: FormatStyle>(_ title: LocalizedStringKey, value: F.FormatInput, format: F)
    where F.FormatInput: Equatable, F.FormatOutput == String {}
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
