import DesignSystem
import Store
import SwiftUI

/// The check that a person is asking for a code, run by a page of Topset's in a web view. It takes no room
/// until the check wants a tap.
struct PersonCheck: View {
    let sender: CodeSender

    var body: some View {
        if let page = sender.page {
            PersonCheckPage(url: page) { sender.take($0) }
                // Nearly transparent rather than hidden, so the page keeps running.
                .frame(height: sender.isAsking ? 72 : 1)
                .opacity(sender.isAsking ? 1 : 0.02)
                .accessibilityHidden(!sender.isAsking)
        }
    }
}
