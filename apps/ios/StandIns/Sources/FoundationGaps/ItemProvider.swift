// How another app hands Topset a file.
import Foundation

public enum NSItemProviderRepresentationVisibility: Int, Sendable { case all, team, group, ownProcess }
public final class NSItemProvider: NSObject, @unchecked Sendable {
    let data: Data?
    public let registeredTypeIdentifiers: [String]
    public var suggestedName: String?
    public override init() { (data, registeredTypeIdentifiers) = (nil, []) }
    public init(item: AnyObject?, typeIdentifier: String?) {
        data = (item as? NSData).map { Data(referencing: $0) }
        registeredTypeIdentifiers = [typeIdentifier].compactMap(\.self)
    }
    public convenience init(object: Any) { self.init() }
    public func registerDataRepresentation(
        forTypeIdentifier identifier: String, visibility: NSItemProviderRepresentationVisibility,
        loadHandler: @escaping @Sendable (@escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress?
    ) {}
    public func hasItemConformingToTypeIdentifier(_ identifier: String) -> Bool {
        registeredTypeIdentifiers.contains(identifier)
    }
    @discardableResult
    public func loadDataRepresentation(
        forTypeIdentifier identifier: String, completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void
    ) -> Progress {
        completionHandler(hasItemConformingToTypeIdentifier(identifier) ? data : nil, nil)
        return Progress(totalUnitCount: 1)
    }
}
public final class NSExtensionItem: NSObject { public var attachments: [NSItemProvider]? }
public final class NSExtensionContext: NSObject {
    public var inputItems: [Any] { [] }
    public func completeRequest(returningItems items: [Any]?, completionHandler: ((Bool) -> Void)? = nil) {}
}
