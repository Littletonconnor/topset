import LinkPresentation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// A link on its way to someone, for `.sheet(item:)`.
public struct SharedLink: Identifiable, Equatable {
    public let url: URL
    /// "Train Strength and Size with me".
    public let title: String
    /// What Messages will show for it.
    public let scene: LinkScene?

    public var id: URL { url }

    public init(url: URL, title: String, scene: LinkScene? = nil) {
        self.url = url
        self.title = title
        self.scene = scene
    }
}

/// The iOS share sheet over a link, with its title on it at once instead of after the page behind the link
/// has loaded. For a link made by the tap itself; one that is there already is a `ShareLink`.
public struct LinkShareSheet: View {
    private let link: SharedLink
    private let onPicture: (Data?) -> Void

    /// - Parameter onPicture: takes the JPEG of the link's scene, drawn as the sheet comes up so the tap never waits
    ///   for it; nil when it couldn't be drawn.
    public init(_ link: SharedLink, onPicture: @escaping (Data?) -> Void) {
        self.link = link
        self.onPicture = onPicture
    }

    public var body: some View {
        Activity(link: link)
            .presentationDetents([.medium, .large])
            .ignoresSafeArea()
            .task(id: link.url) { if let scene = link.scene { onPicture(await scene.jpeg()) } }
    }
}

private struct Activity: UIViewControllerRepresentable {
    let link: SharedLink

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [LinkItem(link)], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// The link, and what the share sheet's header says about it.
final class LinkItem: NSObject, UIActivityItemSource {
    private let link: SharedLink

    init(_ link: SharedLink) { self.link = link }

    func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any { link.url }

    func activityViewController(
        _ controller: UIActivityViewController, itemForActivityType type: UIActivity.ActivityType?
    ) -> Any? { link.url }

    func activityViewController(
        _ controller: UIActivityViewController, subjectForActivityType type: UIActivity.ActivityType?
    ) -> String { link.title }

    func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? { metadata }

    var metadata: LPLinkMetadata {
        let metadata = LPLinkMetadata()
        metadata.originalURL = link.url
        metadata.url = link.url
        metadata.title = link.title
        if let scene = link.scene { metadata.imageProvider = Self.provider(of: scene) }
        return metadata
    }

    /// The scene as a picture, drawn only when the sheet asks for it.
    private static func provider(of scene: LinkScene) -> NSItemProvider {
        let provider = NSItemProvider()
        provider.registerDataRepresentation(forTypeIdentifier: UTType.jpeg.identifier, visibility: .all) { done in
            Task { @MainActor in done(await scene.jpeg(), nil) }
            return nil
        }
        return provider
    }
}
