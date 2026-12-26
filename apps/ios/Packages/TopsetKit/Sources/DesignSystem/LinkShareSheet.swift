import LinkPresentation
import SwiftUI
import UIKit

/// A link on its way to someone, for `.sheet(item:)`.
public struct SharedLink: Identifiable, Equatable {
    public let url: URL
    /// "Train Strength and Size with me".
    public let title: String

    public var id: URL { url }

    public init(url: URL, title: String) {
        self.url = url
        self.title = title
    }
}

/// The iOS share sheet over a link, with its title on it at once instead of after the page behind the link
/// has loaded. For a link made by the tap itself; one that is there already is a `ShareLink`.
public struct LinkShareSheet: View {
    private let link: SharedLink

    public init(_ link: SharedLink) { self.link = link }

    public var body: some View {
        Activity(link: link)
            .presentationDetents([.medium, .large])
            .ignoresSafeArea()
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
        return metadata
    }
}
