public struct LabeledContentStyleConfiguration {
    public struct Label: PrimitiveView {}
    public struct Content: PrimitiveView {}
    public let label: Label
    public let content: Content
}
@MainActor @preconcurrency public protocol LabeledContentStyle {
    associatedtype Body: View
    typealias Configuration = LabeledContentStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
extension View {
    nonisolated public func labeledContentStyle(_ style: some LabeledContentStyle) -> some View { Modified(self) }
}
