@MainActor @preconcurrency public protocol AxisContent {}
@MainActor @preconcurrency public protocol AxisMark {}
public struct AnyAxisMark: AxisMark { nonisolated init() {} }
@resultBuilder public struct AxisMarkBuilder {
    public static func buildExpression(_ mark: some AxisMark) -> AnyAxisMark { AnyAxisMark() }
    public static func buildBlock(_ marks: AnyAxisMark...) -> AnyAxisMark { AnyAxisMark() }
    public static func buildIf(_ mark: AnyAxisMark?) -> AnyAxisMark { AnyAxisMark() }
}
@resultBuilder public struct AxisContentBuilder {
    public static func buildBlock<C: AxisContent>(_ content: C) -> C { content }
}
public struct AxisValue: Sendable {
    public let index = 0
    public func `as`<P: Plottable>(_ type: P.Type) -> P? { nil }
}
public struct AxisMarkPosition: Sendable {
    public static let automatic = Self(), leading = Self(), trailing = Self(), top = Self(), bottom = Self()
}
public struct AxisMarkValues: Sendable {
    public static let automatic = Self()
    public static func automatic(desiredCount: Int? = nil, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil)
        -> Self
    { Self() }
    public static func stride(
        by component: Calendar.Component, count: Int = 1, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil
    ) -> Self { Self() }
}
public struct AxisMarks: AxisContent {
    public init(
        position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic,
        @AxisMarkBuilder content: @escaping (AxisValue) -> some AxisMark
    ) {}
    public init(
        position: AxisMarkPosition = .automatic, values: [some Plottable],
        @AxisMarkBuilder content: @escaping (AxisValue) -> some AxisMark
    ) {}
}
public struct AxisGridLine: AxisMark { public init(centered: Bool? = nil, stroke: StrokeStyle? = nil) {} }
public struct AxisTick: AxisMark {
    public init(centered: Bool? = nil, length: CGFloat? = nil, stroke: StrokeStyle? = nil) {}
}
public struct AxisValueLabel: AxisMark {
    public init<F: FormatStyle>(format: F) where F.FormatOutput == String {}
    public init(
        centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil,
        horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil, @ViewBuilder content: () -> some View
    ) {}
    public init(
        centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil,
        horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil
    ) {}
}
extension AxisMark {
    nonisolated public func foregroundStyle(_ style: some ShapeStyle) -> some AxisMark { AnyAxisMark() }
    nonisolated public func font(_ font: Font?) -> some AxisMark { AnyAxisMark() }
}
public protocol ScaleDomain {}
extension ClosedRange: ScaleDomain where Bound: Plottable {}
extension Array: ScaleDomain where Element: Plottable {}
public struct AutomaticScaleDomain: ScaleDomain, Sendable {}
extension ScaleDomain where Self == AutomaticScaleDomain {
    public static var automatic: Self { Self() }
    public static func automatic(includesZero: Bool? = nil, reversed: Bool? = nil) -> Self { Self() }
}
public protocol ScaleRange {}
public struct PlotDimensionScaleRange: ScaleRange, Sendable {}
extension ScaleRange where Self == PlotDimensionScaleRange {
    public static var plotDimension: Self { Self() }
    public static func plotDimension(padding: CGFloat) -> Self { Self() }
    public static func plotDimension(startPadding: CGFloat = 0, endPadding: CGFloat = 0) -> Self { Self() }
}
extension View {
    nonisolated public func chartXAxis(_ visibility: Visibility) -> some View { modifier(EmptyModifier()) }
    nonisolated public func chartYAxis(_ visibility: Visibility) -> some View { modifier(EmptyModifier()) }
    nonisolated public func chartLegend(_ visibility: Visibility) -> some View { modifier(EmptyModifier()) }
    nonisolated public func chartXAxis<C: AxisContent>(@AxisContentBuilder content: () -> C) -> some View {
        modifier(EmptyModifier())
    }
    nonisolated public func chartYAxis<C: AxisContent>(@AxisContentBuilder content: () -> C) -> some View {
        modifier(EmptyModifier())
    }
    nonisolated public func chartXScale(domain: some ScaleDomain) -> some View { modifier(EmptyModifier()) }
    nonisolated public func chartXScale(range: some ScaleRange) -> some View { modifier(EmptyModifier()) }
    nonisolated public func chartYScale(range: some ScaleRange) -> some View { modifier(EmptyModifier()) }
    nonisolated public func chartYScale(domain: some ScaleDomain) -> some View { modifier(EmptyModifier()) }
    nonisolated public func chartXScale(domain: some ScaleDomain, range: some ScaleRange) -> some View {
        modifier(EmptyModifier())
    }
    nonisolated public func chartYScale(domain: some ScaleDomain, range: some ScaleRange) -> some View {
        modifier(EmptyModifier())
    }
    nonisolated public func chartXSelection<P: Plottable>(value: Binding<P?>) -> some View { modifier(EmptyModifier()) }
}
