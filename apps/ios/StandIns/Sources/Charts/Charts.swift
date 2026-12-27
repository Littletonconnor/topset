@_exported import SwiftUI

public protocol Plottable { associatedtype PrimitivePlottable = Self }
extension Date: Plottable {}
extension Double: Plottable {}
extension Int: Plottable {}
extension String: Plottable {}
public struct PlottableValue<Value: Plottable> {
    public static func value(_ label: LocalizedStringKey, _ value: Value) -> Self { Self() }
    @_disfavoredOverload public static func value(_ label: some StringProtocol, _ value: Value) -> Self { Self() }
    public static func value(_ label: LocalizedStringKey, _ value: Date, unit: Calendar.Component) -> Self
    where Value == Date { Self() }
}
@MainActor @preconcurrency public protocol ChartContent {}
public struct AnyChartContent: ChartContent { nonisolated init() {} }
extension ForEach: ChartContent where Content: ChartContent {
    public init(_ data: Data, @ChartContentBuilder content: @escaping (Data.Element) -> Content)
    where Data.Element: Identifiable, ID == Data.Element.ID { self.init(standIn: ()) }
    public init(
        _ data: Data, id: KeyPath<Data.Element, ID>, @ChartContentBuilder content: @escaping (Data.Element) -> Content
    ) {
        self.init(standIn: ())
    }
}
extension Optional: ChartContent where Wrapped: ChartContent {}
@resultBuilder public struct ChartContentBuilder {
    public static func buildExpression(_ content: some ChartContent) -> AnyChartContent { AnyChartContent() }
    public static func buildBlock(_ content: AnyChartContent...) -> AnyChartContent { AnyChartContent() }
    public static func buildOptional(_ content: AnyChartContent?) -> AnyChartContent { AnyChartContent() }
    public static func buildEither(first: AnyChartContent) -> AnyChartContent { first }
    public static func buildEither(second: AnyChartContent) -> AnyChartContent { second }
    public static func buildLimitedAvailability(_ content: AnyChartContent) -> AnyChartContent { content }
}
public struct LineMark: ChartContent {
    nonisolated public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>) {}
    nonisolated public init<X: Plottable, Y: Plottable, S: Plottable>(
        x: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>
    ) {}
}
public struct PointMark: ChartContent {
    nonisolated public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>) {}
}
public struct MarkDimension: ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral, Sendable {
    public static let automatic = Self()
    public static func fixed(_ value: CGFloat) -> Self { Self() }
    public static func inset(_ value: CGFloat) -> Self { Self() }
    public static func ratio(_ value: CGFloat) -> Self { Self() }
    init() {}
    public init(floatLiteral value: Double) {}
    public init(integerLiteral value: Int) {}
}
public struct MarkStackingMethod: Sendable {
    public static let standard = Self(), normalized = Self(), center = Self(), unstacked = Self()
}
public struct BarMark: ChartContent {
    nonisolated public init<X: Plottable, Y: Plottable>(
        x: PlottableValue<X>, y: PlottableValue<Y>, width: MarkDimension = .automatic,
        height: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard
    ) {}
    nonisolated public init<X: Plottable, Y: Plottable>(
        x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, width: MarkDimension = .automatic
    ) {}
    nonisolated public init<X: Plottable, Y: Plottable>(
        xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, height: MarkDimension = .automatic
    ) {}
}
public struct AreaMark: ChartContent {
    nonisolated public init<X: Plottable, Y: Plottable>(
        x: PlottableValue<X>, y: PlottableValue<Y>, stacking: MarkStackingMethod = .standard
    ) {}
    nonisolated public init<X: Plottable, Y: Plottable>(
        x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>
    ) {}
}
public struct RectangleMark: ChartContent {
    nonisolated public init<X: Plottable, Y: Plottable>(
        x: PlottableValue<X>, y: PlottableValue<Y>, width: MarkDimension = .automatic,
        height: MarkDimension = .automatic
    ) {}
    nonisolated public init<X: Plottable, Y: Plottable>(
        xStart: PlottableValue<X>, xEnd: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>
    ) {}
    nonisolated public init<X: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>) {}
    nonisolated public init<Y: Plottable>(yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) {}
}
public struct RuleMark: ChartContent {
    nonisolated public init<X: Plottable>(x: PlottableValue<X>) {}
    nonisolated public init<Y: Plottable>(y: PlottableValue<Y>) {}
    nonisolated public init<X: Plottable, Y: Plottable>(
        x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>
    ) {}
    nonisolated public init<X: Plottable, Y: Plottable>(
        xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>
    ) {}
}
public struct InterpolationMethod: Sendable {
    public static let linear = Self(), monotone = Self(), catmullRom = Self(), stepStart = Self(), stepCenter = Self(),
        stepEnd = Self()
}
public struct AnnotationPosition: Sendable {
    public static let automatic = Self(), top = Self(), bottom = Self(), overlay = Self(), leading = Self(),
        trailing = Self()
}
public struct AnnotationOverflowResolution: Sendable {
    public struct Strategy: Sendable {
        public static let automatic = Self(), fit = Self(), disabled = Self(), padScale = Self()
        public static func fit(to boundary: Boundary) -> Self { Self() }
        public struct Boundary: Sendable { public static let automatic = Self(), chart = Self(), plot = Self() }
    }
    public init(x: Strategy = .automatic, y: Strategy = .automatic) {}
}
public protocol ChartSymbolShape {}
public struct BasicChartSymbolShape: ChartSymbolShape, Sendable {}
extension ChartSymbolShape where Self == BasicChartSymbolShape {
    public static var circle: Self { Self() }
    public static var square: Self { Self() }
    public static var diamond: Self { Self() }
}
extension ChartContent {
    nonisolated public func symbol(_ symbol: some ChartSymbolShape) -> some ChartContent { AnyChartContent() }
    nonisolated public func symbol<V: View>(@ViewBuilder symbol: () -> V) -> some ChartContent { AnyChartContent() }
    nonisolated public func foregroundStyle(_ style: some ShapeStyle) -> some ChartContent { AnyChartContent() }
    nonisolated public func lineStyle(_ style: StrokeStyle) -> some ChartContent { AnyChartContent() }
    nonisolated public func interpolationMethod(_ method: InterpolationMethod) -> some ChartContent {
        AnyChartContent()
    }
    nonisolated public func symbolSize(_ area: CGFloat) -> some ChartContent { AnyChartContent() }
    nonisolated public func opacity(_ opacity: Double) -> some ChartContent { AnyChartContent() }
    nonisolated public func cornerRadius(_ radius: CGFloat) -> some ChartContent { AnyChartContent() }
    nonisolated public func accessibilityHidden(_ hidden: Bool) -> some ChartContent { AnyChartContent() }
    nonisolated public func accessibilityLabel(_ label: Text) -> some ChartContent { AnyChartContent() }
    nonisolated public func accessibilityLabel(_ label: LocalizedStringKey) -> some ChartContent { AnyChartContent() }
    @_disfavoredOverload nonisolated public func accessibilityLabel(_ label: some StringProtocol) -> some ChartContent {
        AnyChartContent()
    }
    nonisolated public func accessibilityValue(_ value: Text) -> some ChartContent { AnyChartContent() }
    @_disfavoredOverload nonisolated public func accessibilityValue(_ value: some StringProtocol) -> some ChartContent {
        AnyChartContent()
    }
    nonisolated public func clipShape(_ shape: some Shape, style: FillStyle = FillStyle()) -> some ChartContent {
        AnyChartContent()
    }
    nonisolated public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some ChartContent { AnyChartContent() }
    nonisolated public func zIndex(_ value: Double) -> some ChartContent { AnyChartContent() }
    nonisolated public func foregroundStyle(by value: PlottableValue<some Plottable>) -> some ChartContent {
        AnyChartContent()
    }
    nonisolated public func position(by value: PlottableValue<some Plottable>) -> some ChartContent {
        AnyChartContent()
    }
    nonisolated public func annotation<C: View>(
        position: AnnotationPosition = .automatic, alignment: Alignment = .center, spacing: CGFloat? = nil,
        overflowResolution: AnnotationOverflowResolution = AnnotationOverflowResolution(), @ViewBuilder content: () -> C
    ) -> some ChartContent { AnyChartContent() }
}
public struct Chart<Content: ChartContent>: PrimitiveView {
    public init(@ChartContentBuilder content: () -> Content) {}
    public init<Data: RandomAccessCollection, C: ChartContent>(
        _ data: Data, @ChartContentBuilder content: @escaping (Data.Element) -> C
    )
    where Content == ForEach<Data, Data.Element.ID, C>, Data.Element: Identifiable {}
    public init<Data: RandomAccessCollection, ID: Hashable, C: ChartContent>(
        _ data: Data, id: KeyPath<Data.Element, ID>, @ChartContentBuilder content: @escaping (Data.Element) -> C
    ) where Content == ForEach<Data, ID, C> {}
}
