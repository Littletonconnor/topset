import ActivityKit
import AppIntents

@MainActor @preconcurrency public protocol WidgetConfiguration {}
public struct AnyWidgetConfiguration: WidgetConfiguration { nonisolated init() {} }
extension WidgetConfiguration {
    nonisolated public func configurationDisplayName(_ name: LocalizedStringKey) -> some WidgetConfiguration {
        AnyWidgetConfiguration()
    }
    nonisolated public func description(_ text: LocalizedStringKey) -> some WidgetConfiguration {
        AnyWidgetConfiguration()
    }
    nonisolated public func supportedFamilies(_ families: [WidgetFamily]) -> some WidgetConfiguration {
        AnyWidgetConfiguration()
    }
    nonisolated public func contentMarginsDisabled() -> some WidgetConfiguration { AnyWidgetConfiguration() }
}
public struct StaticConfiguration<Content: View>: WidgetConfiguration {
    public init<P: TimelineProvider>(kind: String, provider: P, @ViewBuilder content: @escaping (P.Entry) -> Content) {}
}
public struct AppIntentConfiguration<Intent: WidgetConfigurationIntent, Content: View>: WidgetConfiguration {
    public init<P: AppIntentTimelineProvider>(
        kind: String, intent: Intent.Type = Intent.self, provider: P,
        @ViewBuilder content: @escaping (P.Entry) -> Content
    ) where P.Intent == Intent {}
}
public struct ActivityViewContext<Attributes: ActivityAttributes> {
    public let attributes: Attributes
    public let state: Attributes.ContentState
    public let isStale: Bool
}
public struct ActivityConfiguration<Attributes: ActivityAttributes>: WidgetConfiguration {
    public init(
        for type: Attributes.Type, @ViewBuilder content: @escaping (ActivityViewContext<Attributes>) -> some View,
        dynamicIsland: @escaping (ActivityViewContext<Attributes>) -> DynamicIsland
    ) {}
}
public struct DynamicIslandExpandedRegionPosition: Sendable {
    public static let leading = Self(), trailing = Self(), center = Self(), bottom = Self()
}
@MainActor public struct DynamicIslandExpandedRegion<Content: View> {
    public init(
        _ position: DynamicIslandExpandedRegionPosition, priority: Double = 0, @ViewBuilder content: () -> Content
    ) {}
}
public struct DynamicIslandRegions { nonisolated init() {} }
@resultBuilder public struct DynamicIslandExpandedContentBuilder {
    public static func buildExpression<V: View>(_ region: DynamicIslandExpandedRegion<V>) -> DynamicIslandRegions {
        DynamicIslandRegions()
    }
    public static func buildBlock(_ regions: DynamicIslandRegions...) -> DynamicIslandRegions { DynamicIslandRegions() }
}
@MainActor public struct DynamicIsland {
    public init(
        @DynamicIslandExpandedContentBuilder expanded: () -> DynamicIslandRegions,
        @ViewBuilder compactLeading: () -> some View,
        @ViewBuilder compactTrailing: () -> some View, @ViewBuilder minimal: () -> some View
    ) {}
    public func widgetURL(_ url: URL?) -> DynamicIsland { self }
    public func keylineTint(_ color: Color?) -> DynamicIsland { self }
}
@MainActor @preconcurrency public protocol Widget {
    associatedtype Body: WidgetConfiguration
    init()
    var body: Body { get }
}
@MainActor @preconcurrency public protocol ControlWidgetConfiguration {}
public struct AnyControlConfiguration: ControlWidgetConfiguration { nonisolated init() {} }
extension ControlWidgetConfiguration {
    nonisolated public func displayName(_ name: LocalizedStringResource) -> some ControlWidgetConfiguration {
        AnyControlConfiguration()
    }
    nonisolated public func description(_ text: LocalizedStringResource) -> some ControlWidgetConfiguration {
        AnyControlConfiguration()
    }
}
@MainActor @preconcurrency public protocol ControlWidgetTemplate {}
public struct ControlWidgetButton: ControlWidgetTemplate {
    public init(action: some AppIntent, @ViewBuilder label: @escaping () -> some View) {}
}
public struct StaticControlConfiguration: ControlWidgetConfiguration {
    public init(kind: String, content: @escaping () -> some ControlWidgetTemplate) {}
}
@MainActor @preconcurrency public protocol ControlWidget {
    associatedtype Body: ControlWidgetConfiguration
    init()
    var body: Body { get }
}
public struct WidgetGroup: Widget {
    nonisolated public init() {}
    public var body: some WidgetConfiguration { AnyWidgetConfiguration() }
}
@resultBuilder public struct WidgetBundleBuilder {
    public static func buildExpression(_ widget: some Widget) -> WidgetGroup { WidgetGroup() }
    public static func buildExpression(_ control: some ControlWidget) -> WidgetGroup { WidgetGroup() }
    public static func buildBlock(_ widgets: WidgetGroup...) -> WidgetGroup { WidgetGroup() }
}
@MainActor @preconcurrency public protocol WidgetBundle {
    associatedtype Body: Widget
    init()
    @WidgetBundleBuilder var body: Body { get }
}
extension WidgetBundle { public static func main() {} }

@resultBuilder public struct TimelineEntryBuilder<Entry> {
    public static func buildBlock(_ entries: Entry...) -> [Entry] { entries }
}
public struct ActivityPreviewViewKind: Sendable {
    public static let content = Self()
    public static func dynamicIsland(_ kind: IslandKind) -> Self { Self() }
    public enum IslandKind: Sendable { case compact, expanded, minimal }
}
@freestanding(declaration) public macro Preview<W: Widget, Entry: TimelineEntry>(
    _ name: String? = nil, as family: WidgetFamily, @WidgetBundleBuilder widget: @escaping @MainActor () -> W,
    @TimelineEntryBuilder<Entry> timeline: @escaping @MainActor () -> [Entry]
) = #externalMacro(module: "StandInMacros", type: "PreviewMacro")
@freestanding(declaration) public macro Preview<W: Widget, Attributes: ActivityAttributes>(
    _ name: String? = nil, as kind: ActivityPreviewViewKind, using attributes: Attributes,
    @WidgetBundleBuilder widget: @escaping @MainActor () -> W,
    @TimelineEntryBuilder<Attributes.ContentState> contentStates: @escaping @MainActor () -> [Attributes.ContentState]
) = #externalMacro(module: "StandInMacros", type: "PreviewMacro")
