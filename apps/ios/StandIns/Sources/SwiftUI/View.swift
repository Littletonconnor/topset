@_exported import CoreGraphics
@_exported import CoreTransferable
@_exported import Foundation
@_exported import FoundationGaps
@_exported import Observation
@_exported import UIKit

@MainActor @preconcurrency public protocol View {
    associatedtype Body: View
    @ViewBuilder @MainActor @preconcurrency var body: Body { get }
}

extension Never: View {
    public typealias Body = Never
    public var body: Never { return fatalError() }
}

/// A view with nothing inside: Apple's own views, which never draw on Linux.
public protocol PrimitiveView: View where Body == Never {
    /// The views inside it, for `ScreenReading`.
    var parts: [any View] { get }
    func read(by reader: ScreenReading, at place: String)
}
extension PrimitiveView {
    public var body: Never { fatalError("Stand-in views don't draw") }
    public var parts: [any View] { [] }
    public func read(by reader: ScreenReading, at place: String) { reader.read(parts, at: place) }
}

extension Optional: View, PrimitiveView where Wrapped: View {
    public typealias Body = Never
    public var parts: [any View] { map { [$0] } ?? [] }
}

@resultBuilder public struct ViewBuilder {
    public static func buildExpression<Content: View>(_ content: Content) -> Content { content }
    @available(*, unavailable, message: "this expression does not conform to 'View'")
    public static func buildExpression(_ invalid: Any) -> some View { EmptyView() }
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<Content: View>(_ content: Content) -> Content { content }
    public static func buildBlock<each Content: View>(_ content: repeat each Content) -> TupleView<
        (repeat each Content)
    > {
        var parts: [any View] = []
        repeat parts.append(each content)
        return TupleView((repeat each content), parts: parts)
    }
    public static func buildIf<Content: View>(_ content: Content?) -> Content? { content }
    public static func buildEither<First: View, Second: View>(first: First) -> _ConditionalContent<First, Second> {
        _ConditionalContent(parts: [first], isFirst: true)
    }
    public static func buildEither<First: View, Second: View>(second: Second) -> _ConditionalContent<First, Second> {
        _ConditionalContent(parts: [second], isFirst: false)
    }
    public static func buildLimitedAvailability<Content: View>(_ content: Content) -> AnyView { AnyView(content) }
}

public struct _ConditionalContent<First, Second> {
    nonisolated(unsafe) public var parts: [any View] = []
    nonisolated(unsafe) var isFirst = true
}
extension _ConditionalContent: View, PrimitiveView where First: View, Second: View {
    public typealias Body = Never
    /// The two sides are different views, so what one kept never reaches the other.
    public func read(by reader: ScreenReading, at place: String) {
        reader.read(parts, at: place + (isFirst ? "+" : "-"))
    }
}
public struct TupleView<Content>: PrimitiveView {
    nonisolated(unsafe) public let parts: [any View]
    nonisolated public init(_ value: Content) { parts = [] }
    nonisolated init(_ value: Content, parts: [any View]) { self.parts = parts }
}
public struct EmptyView: PrimitiveView, Sendable { nonisolated public init() {} }
public struct AnyView: PrimitiveView {
    nonisolated(unsafe) public let parts: [any View]
    nonisolated public init(_ view: some View) { parts = [view] }
    nonisolated public init(erasing view: some View) { parts = [view] }
}
public struct EquatableView<Content: View & Equatable>: PrimitiveView {
    nonisolated(unsafe) public let parts: [any View]
    public init(content: Content) { parts = [content] }
}
extension View where Self: Equatable {
    public func equatable() -> EquatableView<Self> { EquatableView(content: self) }
}

@MainActor @preconcurrency public protocol ViewModifier {
    associatedtype Body: View
    typealias Content = _ViewModifier_Content<Self>
    @ViewBuilder @MainActor @preconcurrency func body(content: Content) -> Body
}
public struct _ViewModifier_Content<Modifier: ViewModifier>: PrimitiveView {
    nonisolated(unsafe) public let parts: [any View]
}
public struct ModifiedContent<Content, Modifier> {
    public var content: Content
    public var modifier: Modifier
    nonisolated public init(content: Content, modifier: Modifier) {
        self.content = content
        self.modifier = modifier
    }
}
extension ModifiedContent: View, PrimitiveView where Content: View, Modifier: ViewModifier {
    public typealias Body = Never
    public func read(by reader: ScreenReading, at place: String) { reader.read(content, in: modifier, at: place) }
}
public struct EmptyModifier: ViewModifier {
    nonisolated public init() {}
    public func body(content: Content) -> some View { content }
}

/// What every modifier here answers: the view, and what the modifier adds that `ScreenReading` follows.
public struct Modified<Content: View>: PrimitiveView {
    nonisolated(unsafe) let content: Content
    nonisolated(unsafe) let added: [any View]
    nonisolated(unsafe) let effect: ScreenReading.Effect?
    nonisolated public init(_ content: Content) {
        self.content = content
        added = []
        effect = nil
    }
    nonisolated public init(_ content: Content, with added: [any View]) {
        self.content = content
        self.added = added
        effect = nil
    }
    nonisolated public init(_ content: Content, _ effect: ScreenReading.Effect) {
        self.content = content
        added = []
        self.effect = effect
    }
    public var parts: [any View] { [content] + added }
    public func read(by reader: ScreenReading, at place: String) {
        guard let effect else { return reader.read(parts, at: place) }
        reader.read(content, having: effect, at: place)
    }
}

extension View {
    nonisolated public func modifier<Modifier>(_ modifier: Modifier) -> ModifiedContent<Self, Modifier> {
        ModifiedContent(content: self, modifier: modifier)
    }
}

public protocol DynamicProperty {
    mutating func update()
}
extension DynamicProperty {
    public mutating func update() {}
}
