@_exported import UIKit

public final class LPLinkMetadata: NSObject {
    public var originalURL: URL?
    public var url: URL?
    public var title: String?
    public var iconProvider: NSItemProvider?
    public var imageProvider: NSItemProvider?
}
extension UIActivityItemSource {
    public func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? { nil }
}
