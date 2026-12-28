import Foundation
@_exported import UniformTypeIdentifiers

public protocol Transferable: Sendable {
    associatedtype Representation: TransferRepresentation
    @TransferRepresentationBuilder<Self> static var transferRepresentation: Representation { get }
}
public protocol TransferRepresentation: Sendable { associatedtype Item }
@resultBuilder public struct TransferRepresentationBuilder<Item> {
    public static func buildExpression<C: TransferRepresentation>(_ content: C) -> C where C.Item == Item { content }
    public static func buildBlock<C: TransferRepresentation>(_ content: C) -> C { content }
}
public struct DataRepresentation<Item>: TransferRepresentation {
    public init(exportedContentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data) {}
    public init(importedContentType: UTType, importing: @escaping @Sendable (Data) async throws -> Item) {}
    public init(
        contentType: UTType, exporting: @escaping @Sendable (Item) async throws -> Data,
        importing: @escaping @Sendable (Data) async throws -> Item
    ) {}
}
public struct SentTransferredFile: Sendable { public init(_ file: URL, allowAccessingOriginalFile: Bool = false) {} }
public struct ReceivedTransferredFile: Sendable { public let file: URL }
public struct FileRepresentation<Item>: TransferRepresentation {
    public init(exportedContentType: UTType, exporting: @escaping @Sendable (Item) async throws -> SentTransferredFile)
    {}
    public init(
        importedContentType: UTType, importing: @escaping @Sendable (ReceivedTransferredFile) async throws -> Item
    ) {}
}
public struct CodableRepresentation<Item: Codable>: TransferRepresentation { public init(contentType: UTType) {} }
public struct ProxyRepresentation<Item, Proxy>: TransferRepresentation {
    public init(exporting: @escaping @Sendable (Item) async throws -> Proxy) {}
}
extension TransferRepresentation {
    public func suggestedFileName(_ name: String) -> Self { self }
}
public struct NeverRepresentation<Item>: TransferRepresentation {}
extension String: Transferable {
    public static var transferRepresentation: NeverRepresentation<String> { NeverRepresentation() }
}
extension Data: Transferable {
    public static var transferRepresentation: NeverRepresentation<Data> { NeverRepresentation() }
}
extension URL: Transferable {
    public static var transferRepresentation: NeverRepresentation<URL> { NeverRepresentation() }
}
