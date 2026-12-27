public protocol ShapeStyle: Sendable {}

nonisolated public struct Color: ShapeStyle, PrimitiveView, Hashable, CustomStringConvertible, Sendable {
    public enum RGBColorSpace: Sendable { case sRGB, sRGBLinear, displayP3 }
    public struct Resolved: Hashable, ShapeStyle, Sendable {
        public var red: Float, green: Float, blue: Float, opacity: Float
        public init(red: Float, green: Float, blue: Float, opacity: Float = 1) {
            (self.red, self.green, self.blue, self.opacity) = (red, green, blue, opacity)
        }
        public var cgColor: CGColor {
            CGColor(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(opacity))
        }
    }
    let name: String
    let ui: UIColor
    private init(name: String, _ ui: UIColor = UIColor(red: 0, green: 0, blue: 0, alpha: 1)) {
        self.name = name
        self.ui = ui
    }
    nonisolated public init(
        _ space: RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1
    ) {
        self.init(
            name: "\(red) \(green) \(blue) \(opacity)",
            UIColor(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(opacity)))
    }
    nonisolated public init(_ space: RGBColorSpace = .sRGB, white: Double, opacity: Double = 1) {
        self.init(space, red: white, green: white, blue: white, opacity: opacity)
    }
    nonisolated public init(hue: Double, saturation: Double, brightness: Double, opacity: Double = 1) {
        self.init(name: "\(hue) \(saturation) \(brightness) \(opacity)")
    }
    nonisolated public init(_ name: String, bundle: Bundle? = nil) { self.init(name: name) }
    nonisolated public init(_ color: UIColor) { self.init(uiColor: color) }
    nonisolated public init(uiColor: UIColor) { self.init(name: "\(ObjectIdentifier(uiColor))", uiColor) }
    nonisolated public init(cgColor: CGColor) { self.init(name: "\(ObjectIdentifier(cgColor))") }
    nonisolated public init(_ resolved: Resolved) {
        self.init(
            red: Double(resolved.red), green: Double(resolved.green), blue: Double(resolved.blue),
            opacity: Double(resolved.opacity))
    }
    nonisolated public var description: String { name }
    nonisolated public func resolve(in environment: EnvironmentValues) -> Resolved {
        let traits = UITraitCollection(userInterfaceStyle: environment.colorScheme == .dark ? .dark : .light)
        let parts = ui.resolvedColor(with: traits).components
        return Resolved(
            red: Float(parts.red), green: Float(parts.green), blue: Float(parts.blue), opacity: Float(parts.alpha))
    }
    nonisolated public func opacity(_ opacity: Double) -> Color {
        let ui = ui
        return Color(
            name: "\(name) at \(opacity)",
            UIColor { @Sendable traits in
                let parts = ui.resolvedColor(with: traits).components
                return UIColor(
                    red: parts.red, green: parts.green, blue: parts.blue, alpha: parts.alpha * CGFloat(opacity))
            })
    }
    nonisolated public func mix(with other: Color, by fraction: Double) -> Color {
        Color(name: "\(name)+\(other.name) \(fraction)")
    }
    nonisolated public static func == (lhs: Color, rhs: Color) -> Bool { lhs.name == rhs.name }
    nonisolated public func hash(into hasher: inout Hasher) { hasher.combine(name) }
    public static let red = Color(name: "red"), orange = Color(name: "orange"), yellow = Color(name: "yellow")
    public static let green = Color(name: "green"), mint = Color(name: "mint"), teal = Color(name: "teal")
    public static let blue = Color(name: "blue"), indigo = Color(name: "indigo"), purple = Color(name: "purple")
    public static let pink = Color(name: "pink"), brown = Color(name: "brown"),
        white = Color(name: "white", UIColor(red: 1, green: 1, blue: 1, alpha: 1))
    public static let gray = Color(name: "gray"), black = Color(name: "black"),
        clear = Color(name: "clear", UIColor(red: 0, green: 0, blue: 0, alpha: 0))
    public static let primary = Color(name: "primary"), secondary = Color(name: "secondary")
    public static let accentColor = Color(name: "accent"), cyan = Color(name: "cyan")
}
extension ShapeStyle where Self == Color {
    public static var red: Color { .red }
    public static var orange: Color { .orange }
    public static var yellow: Color { .yellow }
    public static var green: Color { .green }
    public static var blue: Color { .blue }
    public static var white: Color { .white }
    public static var gray: Color { .gray }
    public static var black: Color { .black }
    public static var clear: Color { .clear }
}

public struct HierarchicalShapeStyle: ShapeStyle {
    public static let primary = Self(), secondary = Self(), tertiary = Self(), quaternary = Self()
}
extension ShapeStyle where Self == HierarchicalShapeStyle {
    public static var primary: Self { Self() }
    public static var secondary: Self { Self() }
    public static var tertiary: Self { Self() }
    public static var quaternary: Self { Self() }
}
public struct TintShapeStyle: ShapeStyle { public init() {} }
extension ShapeStyle where Self == TintShapeStyle { public static var tint: Self { Self() } }
public struct BackgroundStyle: ShapeStyle { public init() {} }
extension ShapeStyle where Self == BackgroundStyle { public static var background: Self { Self() } }
public struct SeparatorShapeStyle: ShapeStyle { public init() {} }
extension ShapeStyle where Self == SeparatorShapeStyle { public static var separator: Self { Self() } }
public struct Material: ShapeStyle {}
extension ShapeStyle where Self == Material {
    public static var bar: Self { Self() }
    public static var ultraThinMaterial: Self { Self() }
    public static var thinMaterial: Self { Self() }
    public static var regularMaterial: Self { Self() }
    public static var thickMaterial: Self { Self() }
}
public struct AnyShapeStyle: ShapeStyle { nonisolated public init(_ style: some ShapeStyle) {} }

public struct Gradient: ShapeStyle, Hashable, Sendable {
    public struct Stop: Hashable, Sendable {
        public var color: Color
        public var location: CGFloat
        public init(color: Color, location: CGFloat) {
            self.color = color
            self.location = location
        }
    }
    public var stops: [Stop]
    public init(stops: [Stop]) { self.stops = stops }
    public init(colors: [Color]) { stops = colors.map { Stop(color: $0, location: 0) } }
}
nonisolated public struct LinearGradient: ShapeStyle, PrimitiveView, Sendable {
    nonisolated public init(gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint) {}
    nonisolated public init(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) {}
    nonisolated public init(stops: [Gradient.Stop], startPoint: UnitPoint, endPoint: UnitPoint) {}
}
nonisolated public struct RadialGradient: ShapeStyle, PrimitiveView, Sendable {
    nonisolated public init(gradient: Gradient, center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) {}
    nonisolated public init(colors: [Color], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) {}
    nonisolated public init(stops: [Gradient.Stop], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat) {}
}
extension ShapeStyle where Self == LinearGradient {
    public static func linearGradient(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) -> Self {
        Self(colors: colors, startPoint: startPoint, endPoint: endPoint)
    }
    public static func linearGradient(stops: [Gradient.Stop], startPoint: UnitPoint, endPoint: UnitPoint) -> Self {
        Self(stops: stops, startPoint: startPoint, endPoint: endPoint)
    }
    public static func linearGradient(_ gradient: Gradient, startPoint: UnitPoint, endPoint: UnitPoint) -> Self {
        Self(gradient: gradient, startPoint: startPoint, endPoint: endPoint)
    }
}
extension ShapeStyle where Self == RadialGradient {
    public static func radialGradient(
        colors: [Color], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat
    ) -> Self { Self(colors: colors, center: center, startRadius: startRadius, endRadius: endRadius) }
    public static func radialGradient(
        stops: [Gradient.Stop], center: UnitPoint, startRadius: CGFloat, endRadius: CGFloat
    ) -> Self { Self(stops: stops, center: center, startRadius: startRadius, endRadius: endRadius) }
}
extension ShapeStyle {
    public func shadow(_ style: ShadowStyle) -> some ShapeStyle { self }
    public func opacity(_ opacity: Double) -> some ShapeStyle { self }
}
public struct ShadowStyle: Sendable {
    public static func drop(
        color: Color = .black, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0
    ) -> ShadowStyle { ShadowStyle() }
    public static func inner(
        color: Color = .black, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0
    ) -> ShadowStyle { ShadowStyle() }
}

public struct Font: Hashable, Sendable {
    public enum TextStyle: CaseIterable, Sendable {
        case largeTitle, title, title2, title3, headline, subheadline, body, callout, footnote, caption, caption2
    }
    public struct Weight: Hashable, Sendable {
        let value: Int
        public static let ultraLight = Weight(value: 1), thin = Weight(value: 2), light = Weight(value: 3)
        public static let regular = Weight(value: 4), medium = Weight(value: 5), semibold = Weight(value: 6)
        public static let bold = Weight(value: 7), heavy = Weight(value: 8), black = Weight(value: 9)
    }
    public enum Design: Hashable, Sendable { case `default`, serif, rounded, monospaced }
    public struct Width: Hashable, Sendable {
        public static let compressed = Width(), condensed = Width(), standard = Width(), expanded = Width()
    }
    public enum Leading: Sendable { case standard, tight, loose }
    let style: String
    public static let largeTitle = Font(style: "largeTitle"), title = Font(style: "title")
    public static let title2 = Font(style: "title2"), title3 = Font(style: "title3")
    public static let headline = Font(style: "headline"), subheadline = Font(style: "subheadline")
    public static let body = Font(style: "body"), callout = Font(style: "callout")
    public static let footnote = Font(style: "footnote"), caption = Font(style: "caption")
    public static let caption2 = Font(style: "caption2")
    public static func system(_ style: TextStyle, design: Design? = nil, weight: Weight? = nil) -> Font {
        Font(style: "\(style)")
    }
    public static func system(size: CGFloat, weight: Weight? = nil, design: Design? = nil) -> Font {
        Font(style: "\(size)")
    }
    public func weight(_ weight: Weight) -> Font { self }
    public func width(_ width: Width) -> Font { self }
    public func bold() -> Font { self }
    public func italic() -> Font { self }
    public func monospacedDigit() -> Font { self }
    public func monospaced() -> Font { self }
    public func leading(_ leading: Leading) -> Font { self }
}
public struct StrokeStyle: Hashable, Sendable {
    public var lineWidth: CGFloat
    public init(
        lineWidth: CGFloat = 1, lineCap: CGLineCap = .butt, lineJoin: CGLineJoin = .miter, miterLimit: CGFloat = 10,
        dash: [CGFloat] = [], dashPhase: CGFloat = 0
    ) { self.lineWidth = lineWidth }
}
public struct FillStyle: Hashable, Sendable {
    public init(eoFill: Bool = false, antialiased: Bool = true) {}
}
public enum BlendMode: Sendable {
    case normal, multiply, screen, overlay, plusLighter, destinationOut, luminosity, color
}
public struct ForegroundStyle: ShapeStyle { public init() {} }
extension ShapeStyle where Self == ForegroundStyle { public static var foreground: Self { Self() } }
extension UIColor {
    public convenience init(_ color: Color) { self.init(dynamicProvider: { color.ui.resolvedColor(with: $0) }) }
}
