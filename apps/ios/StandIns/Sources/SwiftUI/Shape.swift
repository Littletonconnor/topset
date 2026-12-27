nonisolated public protocol Shape: Sendable, Animatable, View {
    nonisolated func path(in rect: CGRect) -> Path
    nonisolated func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize
    nonisolated static var role: ShapeRole { get }
}
public enum ShapeRole: Sendable { case fill, stroke, separator }
extension Shape {
    public var body: _ShapeView<Self> { _ShapeView() }
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { .zero }
    nonisolated public static var role: ShapeRole { .fill }
    nonisolated public func fill(_ style: some ShapeStyle, style fill: FillStyle = FillStyle()) -> _ShapeView<Self> {
        _ShapeView()
    }
    nonisolated public func fill(style: FillStyle = FillStyle()) -> _ShapeView<Self> { _ShapeView() }
    nonisolated public func stroke(_ content: some ShapeStyle, style: StrokeStyle, antialiased: Bool = true)
        -> _ShapeView<Self>
    {
        _ShapeView()
    }
    nonisolated public func stroke(_ content: some ShapeStyle, lineWidth: CGFloat = 1, antialiased: Bool = true)
        -> _ShapeView<Self>
    {
        _ShapeView()
    }
    nonisolated public func stroke(style: StrokeStyle) -> AnyShape { AnyShape(self) }
    nonisolated public func stroke(lineWidth: CGFloat = 1) -> AnyShape { AnyShape(self) }
    nonisolated public func trim(from: CGFloat = 0, to: CGFloat = 1) -> AnyShape { AnyShape(self) }
    nonisolated public func rotation(_ angle: Angle, anchor: UnitPoint = .center) -> AnyShape { AnyShape(self) }
    nonisolated public func offset(x: CGFloat = 0, y: CGFloat = 0) -> AnyShape { AnyShape(self) }
    nonisolated public func size(_ size: CGSize) -> AnyShape { AnyShape(self) }
}
nonisolated public protocol InsettableShape: Shape {
    associatedtype InsetShape: InsettableShape
    nonisolated func inset(by amount: CGFloat) -> InsetShape
}
extension InsettableShape {
    nonisolated public func strokeBorder(_ content: some ShapeStyle, style: StrokeStyle, antialiased: Bool = true)
        -> _ShapeView<Self>
    {
        _ShapeView()
    }
    nonisolated public func strokeBorder(_ content: some ShapeStyle, lineWidth: CGFloat = 1, antialiased: Bool = true)
        -> _ShapeView<Self>
    {
        _ShapeView()
    }
}
public struct _ShapeView<Content: Shape>: PrimitiveView {
    nonisolated init() {}
    nonisolated public func fill(_ style: some ShapeStyle, style fill: FillStyle = FillStyle()) -> _ShapeView<Content> {
        self
    }
    nonisolated public func stroke(_ content: some ShapeStyle, style: StrokeStyle, antialiased: Bool = true)
        -> _ShapeView<Content>
    { self }
    nonisolated public func stroke(_ content: some ShapeStyle, lineWidth: CGFloat = 1, antialiased: Bool = true)
        -> _ShapeView<Content>
    { self }
    nonisolated public func strokeBorder(_ content: some ShapeStyle, style: StrokeStyle) -> _ShapeView<Content> { self }
    nonisolated public func strokeBorder(_ content: some ShapeStyle, lineWidth: CGFloat = 1) -> _ShapeView<Content> {
        self
    }
}

public enum RoundedCornerStyle: Sendable { case circular, continuous }
public struct RectangleCornerRadii: Hashable, Sendable {
    public init(
        topLeading: CGFloat = 0, bottomLeading: CGFloat = 0, bottomTrailing: CGFloat = 0, topTrailing: CGFloat = 0
    ) {}
}
nonisolated public struct Circle: InsettableShape {
    public init() {}
    public func path(in rect: CGRect) -> Path { Path(ellipseIn: rect) }
    public func inset(by amount: CGFloat) -> Circle { self }
}
nonisolated public struct Ellipse: InsettableShape {
    public init() {}
    public func path(in rect: CGRect) -> Path { Path(ellipseIn: rect) }
    public func inset(by amount: CGFloat) -> Ellipse { self }
}
nonisolated public struct Rectangle: InsettableShape {
    public init() {}
    public func path(in rect: CGRect) -> Path { Path(rect) }
    public func inset(by amount: CGFloat) -> Rectangle { self }
}
nonisolated public struct Capsule: InsettableShape {
    public init(style: RoundedCornerStyle = .continuous) {}
    public func path(in rect: CGRect) -> Path { Path(rect) }
    public func inset(by amount: CGFloat) -> Capsule { self }
}
nonisolated public struct RoundedRectangle: InsettableShape {
    public init(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) {}
    public init(cornerSize: CGSize, style: RoundedCornerStyle = .continuous) {}
    public func path(in rect: CGRect) -> Path { Path(rect) }
    public func inset(by amount: CGFloat) -> RoundedRectangle { self }
}
nonisolated public struct UnevenRoundedRectangle: InsettableShape {
    public init(cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) {}
    public init(
        topLeadingRadius: CGFloat = 0, bottomLeadingRadius: CGFloat = 0, bottomTrailingRadius: CGFloat = 0,
        topTrailingRadius: CGFloat = 0, style: RoundedCornerStyle = .continuous
    ) {}
    public func path(in rect: CGRect) -> Path { Path(rect) }
    public func inset(by amount: CGFloat) -> UnevenRoundedRectangle { self }
}
nonisolated public struct ContainerRelativeShape: InsettableShape {
    public init() {}
    public func path(in rect: CGRect) -> Path { Path(rect) }
    public func inset(by amount: CGFloat) -> ContainerRelativeShape { self }
}
nonisolated public struct ConcentricRectangle: InsettableShape {
    public init() {}
    public func path(in rect: CGRect) -> Path { Path(rect) }
    public func inset(by amount: CGFloat) -> ConcentricRectangle { self }
}
nonisolated public struct AnyShape: InsettableShape {
    private let shape: any Shape
    public init(_ shape: some Shape) { self.shape = shape }
    public func path(in rect: CGRect) -> Path { shape.path(in: rect) }
    public func inset(by amount: CGFloat) -> AnyShape { self }
}
extension Shape where Self == Circle { public static var circle: Circle { Circle() } }
extension Shape where Self == Ellipse { public static var ellipse: Ellipse { Ellipse() } }
extension Shape where Self == Rectangle { public static var rect: Rectangle { Rectangle() } }
extension Shape where Self == Capsule {
    public static var capsule: Capsule { Capsule() }
    public static func capsule(style: RoundedCornerStyle) -> Capsule { Capsule() }
}
extension Shape where Self == RoundedRectangle {
    public static func rect(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) -> Self {
        Self(cornerRadius: cornerRadius, style: style)
    }
}
extension Shape where Self == UnevenRoundedRectangle {
    public static func rect(
        topLeadingRadius: CGFloat = 0, bottomLeadingRadius: CGFloat = 0, bottomTrailingRadius: CGFloat = 0,
        topTrailingRadius: CGFloat = 0, style: RoundedCornerStyle = .continuous
    ) -> Self { Self() }
}
extension Shape where Self == ContainerRelativeShape { public static var containerRelative: Self { Self() } }

/// Holds its points, so tests that measure a path run here too.
nonisolated public struct Path: Shape, Equatable, LosslessStringConvertible {
    public enum Element: Equatable, Sendable {
        case move(to: CGPoint)
        case line(to: CGPoint)
        case quadCurve(to: CGPoint, control: CGPoint)
        case curve(to: CGPoint, control1: CGPoint, control2: CGPoint)
        case closeSubpath
    }
    private var elements: [Element] = []
    public init() {}
    public init(_ callback: (inout Path) -> Void) { callback(&self) }
    public init(_ rect: CGRect) { addRect(rect) }
    public init(roundedRect rect: CGRect, cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) {
        addRect(rect)
    }
    public init(roundedRect rect: CGRect, cornerSize: CGSize, style: RoundedCornerStyle = .continuous) { addRect(rect) }
    public init(ellipseIn rect: CGRect) { addEllipse(in: rect) }
    public init(_ path: CGPath) {}
    public init?(_ string: String) { return nil }
    public var description: String { "\(elements)" }
    public var isEmpty: Bool { elements.isEmpty }
    public var cgPath: CGPath { CGPath() }
    public var currentPoint: CGPoint? { points.last }
    public func path(in rect: CGRect) -> Path { self }
    public func forEach(_ body: (Element) -> Void) { elements.forEach(body) }
    private var points: [CGPoint] {
        elements.flatMap { element -> [CGPoint] in
            switch element {
            case .move(let point), .line(let point): [point]
            case .quadCurve(let point, let control): [control, point]
            case .curve(let point, let first, let second): [first, second, point]
            case .closeSubpath: []
            }
        }
    }
    public var boundingRect: CGRect {
        guard let first = points.first else { return .null }
        return points.reduce(CGRect(origin: first, size: .zero)) { $0.union(CGRect(origin: $1, size: .zero)) }
    }
    public func contains(_ point: CGPoint, eoFill: Bool = false) -> Bool { boundingRect.contains(point) }
    public mutating func move(to point: CGPoint) { elements.append(.move(to: point)) }
    public mutating func addLine(to point: CGPoint) { elements.append(.line(to: point)) }
    public mutating func addLines(_ points: [CGPoint]) {
        for (place, point) in points.enumerated() { place == 0 ? move(to: point) : addLine(to: point) }
    }
    public mutating func addQuadCurve(to point: CGPoint, control: CGPoint) {
        elements.append(.quadCurve(to: point, control: control))
    }
    public mutating func addCurve(to point: CGPoint, control1: CGPoint, control2: CGPoint) {
        elements.append(.curve(to: point, control1: control1, control2: control2))
    }
    public mutating func closeSubpath() { elements.append(.closeSubpath) }
    public mutating func addRect(_ rect: CGRect, transform: CGAffineTransform = .identity) {
        addLines([
            CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY),
        ])
        closeSubpath()
    }
    public mutating func addRects(_ rects: [CGRect]) { for rect in rects { addRect(rect) } }
    public mutating func addRoundedRect(
        in rect: CGRect, cornerSize: CGSize, style: RoundedCornerStyle = .continuous,
        transform: CGAffineTransform = .identity
    ) { addRect(rect) }
    public mutating func addRoundedRect(
        in rect: CGRect, cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous
    ) { addRect(rect) }
    public mutating func addEllipse(in rect: CGRect, transform: CGAffineTransform = .identity) { addRect(rect) }
    public mutating func addArc(
        center: CGPoint, radius: CGFloat, startAngle: Angle, endAngle: Angle, clockwise: Bool,
        transform: CGAffineTransform = .identity
    ) {
        for angle in [startAngle, endAngle] {
            addLine(
                to: CGPoint(
                    x: center.x + radius * CGFloat(cos(angle.radians)),
                    y: center.y + radius * CGFloat(sin(angle.radians))))
        }
    }
    public mutating func addArc(tangent1End: CGPoint, tangent2End: CGPoint, radius: CGFloat) {
        addLine(to: tangent1End)
        addLine(to: tangent2End)
    }
    public mutating func addPath(_ path: Path, transform: CGAffineTransform = .identity) {
        elements += path.applying(transform).elements
    }
    public func applying(_ transform: CGAffineTransform) -> Path {
        var moved = Path()
        moved.elements = elements.map { element in
            switch element {
            case .move(let point): .move(to: point.applying(transform))
            case .line(let point): .line(to: point.applying(transform))
            case .quadCurve(let point, let control):
                .quadCurve(to: point.applying(transform), control: control.applying(transform))
            case .curve(let point, let first, let second):
                .curve(
                    to: point.applying(transform), control1: first.applying(transform),
                    control2: second.applying(transform))
            case .closeSubpath: .closeSubpath
            }
        }
        return moved
    }
    public func offsetBy(dx: CGFloat, dy: CGFloat) -> Path { applying(CGAffineTransform(translationX: dx, y: dy)) }
    public func strokedPath(_ style: StrokeStyle) -> Path { self }
    public func trimmedPath(from: CGFloat, to: CGFloat) -> Path { self }
    public func union(_ other: Path, eoFill: Bool = false) -> Path {
        var both = self
        both.addPath(other)
        return both
    }
    public func subtracting(_ other: Path, eoFill: Bool = false) -> Path { self }
    public func intersection(_ other: Path, eoFill: Bool = false) -> Path { self }
}
