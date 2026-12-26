import LinkPresentation
import SwiftUI
import UIKit

/// The iOS share sheet over a program's link, with the program's name on it at once instead of after the
/// page behind the link has loaded.
struct ProgramShareSheet: UIViewControllerRepresentable {
    let url: URL
    let name: String

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [ProgramLinkItem(url: url, name: name)], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// The link, and what the share sheet's header says about it.
final class ProgramLinkItem: NSObject, UIActivityItemSource {
    private let url: URL
    private let name: String

    init(url: URL, name: String) {
        self.url = url
        self.name = name
    }

    func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any { url }

    func activityViewController(
        _ controller: UIActivityViewController, itemForActivityType type: UIActivity.ActivityType?
    ) -> Any? { url }

    func activityViewController(
        _ controller: UIActivityViewController, subjectForActivityType type: UIActivity.ActivityType?
    ) -> String { title }

    func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.originalURL = url
        metadata.url = url
        metadata.title = title
        return metadata
    }

    var title: String { String(localized: "Train \(name) with me") }
}
