import ActivityKit
import AppIntents
@_exported import SwiftUI

public enum WidgetFamily: Int, CaseIterable, Sendable {
    case systemSmall, systemMedium, systemLarge, systemExtraLarge, accessoryCorner, accessoryCircular,
        accessoryRectangular
    case accessoryInline
}
public struct WidgetRenderingMode: Equatable, Sendable {
    let name: String
    public static let fullColor = Self(name: "fullColor"), accented = Self(name: "accented"),
        vibrant = Self(name: "vibrant")
}
public struct WidgetAccentedRenderingMode: Sendable {
    public static let fullColor = Self(), accented = Self(), desaturated = Self()
}
extension Image { public func widgetAccentedRenderingMode(_ mode: WidgetAccentedRenderingMode?) -> some View { self } }
extension EnvironmentValues {
    public var widgetFamily: WidgetFamily { .systemSmall }
    public var widgetRenderingMode: WidgetRenderingMode { .fullColor }
    public var showsWidgetContainerBackground: Bool { true }
    public var widgetContentMargins: EdgeInsets { EdgeInsets() }
}
public struct ContainerBackgroundPlacement: Sendable { public static let widget = Self() }
extension View {
    nonisolated public func containerBackground<S: ShapeStyle>(_ style: S, for placement: ContainerBackgroundPlacement)
        -> some View
    { modifier(EmptyModifier()) }
    nonisolated public func containerBackground<V: View>(
        for placement: ContainerBackgroundPlacement, alignment: Alignment = .center, @ViewBuilder content: () -> V
    ) -> some View { modifier(EmptyModifier()) }
    nonisolated public func widgetURL(_ url: URL?) -> some View { modifier(EmptyModifier()) }
    nonisolated public func widgetAccentable(_ accentable: Bool = true) -> some View { modifier(EmptyModifier()) }
    nonisolated public func widgetLabel(_ label: LocalizedStringKey) -> some View { modifier(EmptyModifier()) }
    nonisolated public func activityBackgroundTint(_ color: Color?) -> some View { modifier(EmptyModifier()) }
    nonisolated public func activitySystemActionForegroundColor(_ color: Color?) -> some View {
        modifier(EmptyModifier())
    }
}
public struct AccessoryWidgetBackground: PrimitiveView { public init() {} }

public protocol TimelineEntry { var date: Date { get } }
public struct TimelineReloadPolicy: Sendable {
    public static let atEnd = Self(), never = Self()
    public static func after(_ date: Date) -> Self { Self() }
}
public struct Timeline<Entry: TimelineEntry> {
    public let entries: [Entry]
    public let policy: TimelineReloadPolicy
    public init(entries: [Entry], policy: TimelineReloadPolicy) { (self.entries, self.policy) = (entries, policy) }
}
extension Timeline: Sendable where Entry: Sendable {}
public struct TimelineProviderContext: Sendable {
    public let family = WidgetFamily.systemSmall
    public let isPreview = false
    public let displaySize = CGSize.zero
}
@preconcurrency public protocol TimelineProvider {
    associatedtype Entry: TimelineEntry
    typealias Context = TimelineProviderContext
    func placeholder(in context: Context) -> Entry
    func getSnapshot(in context: Context, completion: @escaping @Sendable (Entry) -> Void)
    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<Entry>) -> Void)
}
public protocol AppIntentTimelineProvider {
    associatedtype Entry: TimelineEntry
    associatedtype Intent: WidgetConfigurationIntent
    typealias Context = TimelineProviderContext
    func placeholder(in context: Context) -> Entry
    func snapshot(for configuration: Intent, in context: Context) async -> Entry
    func timeline(for configuration: Intent, in context: Context) async -> Timeline<Entry>
}
public final class WidgetCenter: Sendable {
    public static let shared = WidgetCenter()
    public func reloadAllTimelines() {}
    public func reloadTimelines(ofKind kind: String) {}
}
public struct ControlCenter: Sendable {
    public static let shared = ControlCenter()
    public func reloadAllControls() {}
}
