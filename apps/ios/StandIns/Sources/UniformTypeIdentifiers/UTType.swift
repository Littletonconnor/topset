import Foundation
import FoundationGaps

public struct UTType: Hashable, Codable, Sendable {
    public let identifier: String

    public init?(_ identifier: String) { self.identifier = identifier }
    public init?(filenameExtension: String, conformingTo: UTType = .data) { identifier = "public.\(filenameExtension)" }
    private init(known: String) { identifier = known }

    public init(exportedAs identifier: String, conformingTo: UTType? = nil) { self.identifier = identifier }
    public init(importedAs identifier: String, conformingTo: UTType? = nil) { self.identifier = identifier }

    public var preferredFilenameExtension: String? { identifier.split(separator: ".").last.map(String.init) }
    public func conforms(to type: UTType) -> Bool {
        let texts = [UTType.plainText, .json, .commaSeparatedText, .tabSeparatedText]
        return type == self || type == .data || type == .item || (type == .text && texts.contains(self))
    }

    public static let data = UTType(known: "public.data"), text = UTType(known: "public.text")
    public static let plainText = UTType(known: "public.plain-text"), json = UTType(known: "public.json")
    public static let commaSeparatedText = UTType(known: "public.comma-separated-values-text")
    public static let tabSeparatedText = UTType(known: "public.tab-separated-values-text")
    public static let image = UTType(known: "public.image"), jpeg = UTType(known: "public.jpeg")
    public static let png = UTType(known: "public.png"), url = UTType(known: "public.url")
    public static let fileURL = UTType(known: "public.file-url"), zip = UTType(known: "public.zip-archive")
    public static let item = UTType(known: "public.item"), content = UTType(known: "public.content")
    public static let spreadsheet = UTType(known: "public.spreadsheet")
}
extension NSItemProvider {
    public var registeredContentTypes: [UTType] { registeredTypeIdentifiers.compactMap { UTType($0) } }
    @discardableResult
    public func loadDataRepresentation(
        for type: UTType, completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void
    ) -> Progress { loadDataRepresentation(forTypeIdentifier: type.identifier, completionHandler: completionHandler) }
    @discardableResult
    public func loadFileRepresentation(
        for type: UTType, openInPlace: Bool = false,
        completionHandler: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void
    ) -> Progress { Progress(totalUnitCount: 1) }
}
