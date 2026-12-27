public struct NavigationBarItem: Sendable {
    public enum TitleDisplayMode: Sendable { case automatic, inline, large }
}
public struct ToolbarTitleDisplayMode: Sendable {
    public static let automatic = Self(), inline = Self(), large = Self(), inlineLarge = Self()
}
public struct ToolbarPlacement: Sendable {
    public static let automatic = Self(), navigationBar = Self(), tabBar = Self(), bottomBar = Self()
}
public struct ToolbarItemPlacement: Sendable {
    public static let automatic = Self(), principal = Self(), topBarLeading = Self(), topBarTrailing = Self()
    public static let primaryAction = Self(), secondaryAction = Self(), confirmationAction = Self()
    public static let cancellationAction = Self(), destructiveAction = Self(), bottomBar = Self(), keyboard = Self()
    public static let navigation = Self(), title = Self(), subtitle = Self(), largeTitle = Self(),
        largeSubtitle = Self()
}
public struct ToolbarDefaultItemKind: Sendable {
    public static let search = Self(), sidebarToggle = Self(), title = Self()
}
@MainActor @preconcurrency public protocol ToolbarContent {
    associatedtype Body: ToolbarContent
    @ToolbarContentBuilder var body: Body { get }
}
public protocol PrimitiveToolbarContent: ToolbarContent where Body == Never { var parts: [any View] { get } }
extension PrimitiveToolbarContent {
    public var body: Never { return fatalError() }
    public var parts: [any View] { [] }
}
extension Never: ToolbarContent {}
public struct ToolbarItem<Content: View>: PrimitiveToolbarContent {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) {
        parts = [content()]
    }
}
public struct ToolbarItemGroup<Content: View>: PrimitiveToolbarContent {
    nonisolated(unsafe) public private(set) var parts: [any View] = []

    nonisolated public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) {
        parts = [content()]
    }
}
public struct SpacerSizing: Sendable { public static let flexible = Self(), fixed = Self() }
public struct ToolbarSpacer: PrimitiveToolbarContent {
    nonisolated public init(_ sizing: SpacerSizing = .flexible, placement: ToolbarItemPlacement = .automatic) {}
}
public struct DefaultToolbarItem: PrimitiveToolbarContent {
    nonisolated public init(kind: ToolbarDefaultItemKind, placement: ToolbarItemPlacement = .automatic) {}
}
/// Toolbar content as a view, so `ScreenReading` reads it with the screen it is on.
public struct ToolbarItems: ToolbarContent, PrimitiveView {
    public typealias Body = Never
    public var body: Never { return fatalError() }
    nonisolated(unsafe) let items: [any ToolbarContent]
    nonisolated init(_ items: [any ToolbarContent] = []) { self.items = items }
    public func read(by reader: ScreenReading, at place: String) {
        for (index, item) in items.enumerated() { reader.read(toolbar: item, at: "\(place).\(index)") }
    }
}
extension ToolbarContent {
    nonisolated public func sharedBackgroundVisibility(_ visibility: Visibility) -> some ToolbarContent {
        ToolbarItems([self])
    }
    nonisolated public func matchedTransitionSource(id: some Hashable, in namespace: Namespace.ID)
        -> some ToolbarContent
    { ToolbarItems([self]) }
}
@resultBuilder public struct ToolbarContentBuilder {
    public static func buildExpression(_ content: some ToolbarContent) -> ToolbarItems { ToolbarItems([content]) }
    public static func buildBlock(_ content: ToolbarItems...) -> ToolbarItems { ToolbarItems(content) }
    public static func buildOptional(_ content: ToolbarItems?) -> ToolbarItems { content ?? ToolbarItems() }
    public static func buildEither(first: ToolbarItems) -> ToolbarItems { first }
    public static func buildEither(second: ToolbarItems) -> ToolbarItems { second }
    public static func buildLimitedAvailability(_ content: ToolbarItems) -> ToolbarItems { content }
}
extension View {
    nonisolated public func toolbar<C: View>(@ViewBuilder content: () -> C) -> some View {
        Modified(self, with: [content()])
    }
    nonisolated public func toolbar<C: ToolbarContent>(@ToolbarContentBuilder content: () -> C) -> some View {
        Modified(self, with: [ToolbarItems([content()])])
    }
    nonisolated public func toolbar(_ visibility: Visibility, for bars: ToolbarPlacement...) -> some View {
        Modified(self)
    }
    nonisolated public func toolbarVisibility(_ visibility: Visibility, for bars: ToolbarPlacement...) -> some View {
        Modified(self)
    }
    nonisolated public func toolbarBackground(_ style: some ShapeStyle, for bars: ToolbarPlacement...) -> some View {
        Modified(self)
    }
    nonisolated public func toolbarBackgroundVisibility(_ visibility: Visibility, for bars: ToolbarPlacement...)
        -> some View
    { Modified(self) }
    nonisolated public func toolbarColorScheme(_ scheme: ColorScheme?, for bars: ToolbarPlacement...) -> some View {
        Modified(self)
    }
    nonisolated public func toolbarTitleDisplayMode(_ mode: ToolbarTitleDisplayMode) -> some View { Modified(self) }
    nonisolated public func toolbarTitleMenu<C: View>(@ViewBuilder content: () -> C) -> some View {
        Modified(self, with: [content()])
    }
    nonisolated public func navigationTitle(_ title: LocalizedStringKey) -> some View {
        Modified(self, with: [Text(title)])
    }
    nonisolated public func navigationTitle(_ title: Text) -> some View { Modified(self, with: [title]) }
    @_disfavoredOverload nonisolated public func navigationTitle(_ title: some StringProtocol) -> some View {
        Modified(self, with: [Text(title)])
    }
    nonisolated public func navigationSubtitle(_ title: LocalizedStringKey) -> some View { Modified(self) }
    nonisolated public func navigationSubtitle(_ title: Text) -> some View { Modified(self) }
    @_disfavoredOverload nonisolated public func navigationSubtitle(_ title: some StringProtocol) -> some View {
        Modified(self)
    }
    nonisolated public func navigationBarTitleDisplayMode(_ mode: NavigationBarItem.TitleDisplayMode) -> some View {
        Modified(self)
    }
    nonisolated public func navigationBarBackButtonHidden(_ hidden: Bool = true) -> some View { Modified(self) }
    nonisolated public func navigationLinkIndicatorVisibility(_ visibility: Visibility) -> some View { Modified(self) }
    nonisolated public func navigationDestination<D: Hashable, C: View>(
        for data: D.Type, @ViewBuilder destination: @escaping (D) -> C
    ) -> some View { Modified(self, .opens(ObjectIdentifier(data)) { ($0 as? D).map { destination($0) } }) }
    nonisolated public func navigationDestination<V: View>(
        isPresented: Binding<Bool>, @ViewBuilder destination: () -> V
    ) -> some View { Modified(self, with: isPresented.wrappedValue ? [destination()] : []) }
    nonisolated public func navigationDestination<D: Hashable, C: View>(
        item: Binding<D?>, @ViewBuilder destination: @escaping (D) -> C
    ) -> some View { Modified(self, .shows({ item.wrappedValue = nil }) { item.wrappedValue.map { destination($0) } }) }
    nonisolated public func tabBarMinimizeBehavior(_ behavior: TabBarMinimizeBehavior) -> some View { Modified(self) }
    nonisolated public func tabViewBottomAccessory<C: View>(@ViewBuilder content: () -> C) -> some View {
        Modified(self, with: [content()])
    }
    nonisolated public func tabViewBottomAccessory<C: View>(isEnabled: Bool, @ViewBuilder content: () -> C) -> some View
    { Modified(self, with: [content()]) }
    nonisolated public func tabItem<V: View>(@ViewBuilder _ label: () -> V) -> some View { Modified(self) }
}
public struct TabBarMinimizeBehavior: Hashable, Sendable {
    public static let automatic = Self(), onScrollDown = Self(), onScrollUp = Self(), never = Self()
}
