public struct LocalizedStringKey: Equatable, ExpressibleByStringInterpolation {
    let key: String
    public init(_ value: String) { key = value }
    public init(stringLiteral value: String) { key = value }
    public init(stringInterpolation: StringInterpolation) { key = stringInterpolation.key }
    public struct StringInterpolation: StringInterpolationProtocol {
        var key = ""
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ literal: String) { key += literal }
        public mutating func appendInterpolation(_ string: String) { key += string }
        public mutating func appendInterpolation(_ string: Substring) { key += string }
        public mutating func appendInterpolation(_ value: some FixedWidthInteger) { key += "\(value)" }
        public mutating func appendInterpolation(_ value: some BinaryFloatingPoint & CVarArg) { key += "\(value)" }
        public mutating func appendInterpolation(_ value: some FixedWidthInteger, specifier: String) {
            key += "\(value)"
        }
        public mutating func appendInterpolation(_ value: some BinaryFloatingPoint & CVarArg, specifier: String) {
            key += "\(value)"
        }
        public mutating func appendInterpolation<F: FormatStyle>(_ input: F.FormatInput, format: F)
        where F.FormatInput: Equatable, F.FormatOutput == String { key += format.format(input) }
        public mutating func appendInterpolation(_ text: Text) { key += text.words }
        public mutating func appendInterpolation(_ string: AttributedString) { key += String(string.characters) }
        public mutating func appendInterpolation(_ resource: LocalizedStringResource) { key += resource.key }
        public mutating func appendInterpolation(_ image: Image) {}
        public mutating func appendInterpolation(_ date: Date, style: Text.DateStyle) {}
        public mutating func appendInterpolation(_ dates: ClosedRange<Date>) {}
        public mutating func appendInterpolation(
            timerInterval: ClosedRange<Date>, pauseTime: Date? = nil, countsDown: Bool = true, showsHours: Bool = true
        ) {}
        @available(
            *, deprecated,
            message: "Localized string interpolation produces an unlocalized, debug description for this type of value."
        )
        @_disfavoredOverload public mutating func appendInterpolation<T>(_ value: T) { key += "\(value)" }
    }
}
extension LocalizedStringKey: Sendable {}

public struct Text: PrimitiveView, Equatable, Sendable {
    public struct DateStyle: Sendable {
        public static let time = Self(), date = Self(), relative = Self(), offset = Self(), timer = Self()
    }
    public enum Case: Sendable { case uppercase, lowercase }
    public enum TruncationMode: Sendable { case head, middle, tail }
    public struct LineStyle: Hashable, Sendable {
        public enum Pattern: Sendable { case solid, dot, dash }
        public init(pattern: Pattern = .solid, color: Color? = nil) {}
        public static let single = LineStyle()
    }
    public struct Scale: Hashable, Sendable { public static let `default` = Scale(), secondary = Scale() }
    let words: String
    public func read(by reader: ScreenReading, at place: String) { reader.saw(words) }
    nonisolated public init(verbatim content: String) { words = content }
    nonisolated public init(
        _ key: LocalizedStringKey, tableName: String? = nil, bundle: Bundle? = nil, comment: StaticString? = nil
    ) { words = key.key }
    @_disfavoredOverload nonisolated public init(_ content: some StringProtocol) { words = String(content) }
    nonisolated public init(_ content: AttributedString) { words = String(content.characters) }
    @_disfavoredOverload nonisolated public init(_ resource: LocalizedStringResource) { words = resource.key }
    nonisolated public init(_ date: Date, style: DateStyle) { words = "" }
    nonisolated public init(_ dates: ClosedRange<Date>) { words = "" }
    nonisolated public init(_ interval: DateInterval) { words = "" }
    nonisolated public init(_ image: Image) { words = "" }
    nonisolated public init(
        timerInterval: ClosedRange<Date>, pauseTime: Date? = nil, countsDown: Bool = true, showsHours: Bool = true
    ) { words = "" }
    nonisolated public init<F: FormatStyle>(_ input: F.FormatInput, format: F)
    where F.FormatInput: Equatable, F.FormatOutput == String { words = format.format(input) }
    nonisolated public static func == (lhs: Text, rhs: Text) -> Bool { lhs.words == rhs.words }
    @available(*, deprecated, message: "Use string interpolation on `Text` instead: `Text(\"Hello \\(name)\")`")
    nonisolated public static func + (lhs: Text, rhs: Text) -> Text { Text(verbatim: lhs.words + rhs.words) }
    nonisolated public func font(_ font: Font?) -> Text { self }
    nonisolated public func fontWeight(_ weight: Font.Weight?) -> Text { self }
    nonisolated public func fontWidth(_ width: Font.Width?) -> Text { self }
    nonisolated public func fontDesign(_ design: Font.Design?) -> Text { self }
    nonisolated public func bold() -> Text { self }
    nonisolated public func bold(_ isActive: Bool) -> Text { self }
    nonisolated public func italic() -> Text { self }
    nonisolated public func monospacedDigit() -> Text { self }
    nonisolated public func underline(_ isActive: Bool = true, pattern: LineStyle.Pattern = .solid, color: Color? = nil)
        -> Text
    { self }
    nonisolated public func strikethrough(
        _ isActive: Bool = true, pattern: LineStyle.Pattern = .solid, color: Color? = nil
    ) -> Text { self }
    nonisolated public func kerning(_ kerning: CGFloat) -> Text { self }
    nonisolated public func tracking(_ tracking: CGFloat) -> Text { self }
    nonisolated public func baselineOffset(_ offset: CGFloat) -> Text { self }
    nonisolated public func foregroundStyle(_ style: some ShapeStyle) -> Text { self }
    nonisolated public func textScale(_ scale: Scale, isEnabled: Bool = true) -> Text { self }
    nonisolated public func accessibilityLabel(_ label: LocalizedStringKey) -> Text { self }
    @_disfavoredOverload nonisolated public func accessibilityLabel(_ label: some StringProtocol) -> Text { self }
    nonisolated public func accessibilityLabel(_ label: Text) -> Text { self }
}

public struct Image: PrimitiveView, Equatable, Sendable {
    public enum Scale: Sendable { case small, medium, large }
    public enum TemplateRenderingMode: Sendable { case template, original }
    public enum Interpolation: Sendable { case none, low, medium, high }
    public enum ResizingMode: Sendable { case tile, stretch }
    public enum Orientation: UInt8, Sendable { case up, down, left, right }
    nonisolated public init(systemName: String) {}
    nonisolated public init(systemName: String, variableValue: Double?) {}
    nonisolated public init(_ name: String, bundle: Bundle? = nil) {}
    nonisolated public init(_ name: String, bundle: Bundle? = nil, label: Text) {}
    nonisolated public init(decorative name: String, bundle: Bundle? = nil) {}
    nonisolated public init(uiImage: UIImage) {}
    nonisolated public init(_ image: CGImage, scale: CGFloat, orientation: Orientation = .up, label: Text) {}
    nonisolated public init(decorative image: CGImage, scale: CGFloat, orientation: Orientation = .up) {}
    nonisolated public init(
        size: CGSize, label: Text? = nil, opaque: Bool = false, renderer: @escaping (inout GraphicsContext) -> Void
    ) {}
    nonisolated public func resizable(capInsets: EdgeInsets = EdgeInsets(), resizingMode: ResizingMode = .stretch)
        -> Image
    { self }
    nonisolated public func renderingMode(_ mode: TemplateRenderingMode?) -> Image { self }
    nonisolated public func interpolation(_ interpolation: Interpolation) -> Image { self }
    nonisolated public func antialiased(_ isAntialiased: Bool) -> Image { self }
    nonisolated public func symbolRenderingMode(_ mode: SymbolRenderingMode?) -> Image { self }
    nonisolated public func symbolVariableValueMode(_ mode: SymbolRenderingMode?) -> Image { self }
    nonisolated public static func == (lhs: Image, rhs: Image) -> Bool { true }
}
public struct SymbolRenderingMode: Sendable {
    public static let monochrome = Self(), multicolor = Self(), hierarchical = Self(), palette = Self()
}
public struct SymbolVariants: Hashable, Sendable {
    public static let none = Self(), fill = Self(), circle = Self(), slash = Self()
}
public protocol SymbolEffect {}
public protocol IndefiniteSymbolEffect {}
public protocol DiscreteSymbolEffect {}
public protocol ContentTransitionSymbolEffect {}
public struct BounceSymbolEffect: SymbolEffect, DiscreteSymbolEffect, Sendable {
    public var up: Self { self }
    public var down: Self { self }
}
public struct PulseSymbolEffect: SymbolEffect, IndefiniteSymbolEffect, DiscreteSymbolEffect, Sendable {}
public struct ReplaceSymbolEffect: SymbolEffect, ContentTransitionSymbolEffect, Sendable {
    public var downUp: Self { self }
    public var upUp: Self { self }
}
public struct VariableColorSymbolEffect: SymbolEffect, IndefiniteSymbolEffect, DiscreteSymbolEffect, Sendable {
    public var iterative: Self { self }
    public var reversing: Self { self }
    public var cumulative: Self { self }
}
extension SymbolEffect where Self == BounceSymbolEffect { public static var bounce: Self { Self() } }
extension SymbolEffect where Self == PulseSymbolEffect { public static var pulse: Self { Self() } }
extension SymbolEffect where Self == ReplaceSymbolEffect { public static var replace: Self { Self() } }
extension SymbolEffect where Self == VariableColorSymbolEffect { public static var variableColor: Self { Self() } }
public struct SymbolEffectOptions: Sendable {
    public static let `default` = Self(), repeating = Self(), nonRepeating = Self()
    public static func `repeat`(_ count: Int) -> Self { Self() }
    public static func speed(_ speed: Double) -> Self { Self() }
}

public struct ContentTransition: Equatable, Sendable {
    public static let identity = Self(), opacity = Self(), interpolate = Self()
    public static func numericText(countsDown: Bool = false) -> Self { Self() }
    public static func numericText(value: Double) -> Self { Self() }
    public static func symbolEffect(
        _ effect: some ContentTransitionSymbolEffect & SymbolEffect, options: SymbolEffectOptions = .default
    ) -> Self { Self() }
}
