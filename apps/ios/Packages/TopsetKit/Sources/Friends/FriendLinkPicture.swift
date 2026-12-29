import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Gives the lifter's friend link the picture Messages shows for it, with their first name on it. It is drawn once for
/// each link and name, a moment after the sheet has come up so nothing waits for it.
struct FriendLinkPicture: ViewModifier {
    let sync: SyncService
    let link: FriendLinkRecord?

    @Environment(\.modelContext) private var context
    @Query private var athletes: [Athlete]

    /// What the picture is drawn for.
    private struct Face: Equatable {
        let link: FriendLinkRecord?
        let name: String
    }

    private var face: Face {
        let named = athletes.first { !$0.isUnnamed }
        return Face(link: link, name: named.map { FriendsText.firstName($0.displayName) } ?? "")
    }

    func body(content: Content) -> some View {
        content.task(id: face) { await draw(face) }
    }

    private func draw(_ face: Face) async {
        let book = LinkBook(context: context)
        guard let link = face.link, book.needsPicture(link, name: face.name) else { return }
        try? await Task.sleep(for: .milliseconds(500))
        guard !Task.isCancelled else { return }
        book.keep(await LinkScene.friend(name: face.name).jpeg(), forFriendLink: link, name: face.name)
        sync.schedule(after: .zero)
    }
}
