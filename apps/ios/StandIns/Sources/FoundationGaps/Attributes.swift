import Foundation

public struct InlinePresentationIntent: OptionSet, Hashable, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let emphasized = Self(rawValue: 1), stronglyEmphasized = Self(rawValue: 2), code = Self(rawValue: 4)
}
extension AttributeScopes {
    public struct PresentationAttributes: AttributeScope {
        public enum InlineKey: AttributedStringKey {
            public typealias Value = InlinePresentationIntent
            public static let name = "NSInlinePresentationIntent"
        }
        public let inlinePresentationIntent: InlineKey
    }
}
extension AttributeDynamicLookup {
    public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.PresentationAttributes, T>)
        -> T
    {
        self[T.self]
    }
}
extension AttributedString {
    public struct MarkdownParsingOptions: Sendable { public init() {} }
    public init(markdown: String, options: MarkdownParsingOptions = MarkdownParsingOptions(), baseURL: URL? = nil)
        throws
    {
        self.init(markdown)
    }
}
