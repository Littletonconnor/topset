import DesignSystem
import Store
import SwiftUI
import UIKit

/// "Invited by a friend?" on Welcome. iOS hands a new app nothing from the link that led to it, so the link's page
/// copied it, and Apple's own Paste button brings it in without a permission alert. It shows only while the
/// clipboard holds a link, which iOS says without reading it, and takes no space otherwise.
struct InviteRow: View {
    /// A friend's link is kept, and opens once they are in.
    let isSaved: Bool
    /// Keeps the friend's link in what was pasted, and says whether there was one.
    let onPaste: (String) -> Bool

    @Environment(\.scenePhase) private var scenePhase
    @State private var holdsLink = false
    @State private var paste = Paste.waiting

    /// What the last paste brought.
    private enum Paste { case waiting, invite, somethingElse }

    private var isKept: Bool { isSaved || paste == .invite }

    var body: some View {
        // A group, so the empty row still checks the clipboard.
        VStack(spacing: 0) {
            if isKept {
                saved
            } else if holdsLink {
                offer
            }
        }
        .motion(.fade, value: isKept)
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            holdsLink = await Self.clipboardHoldsLink()
        }
    }

    private var offer: some View {
        HStack(spacing: Space.s3) {
            Text(paste == .somethingElse ? "Copy your friend’s link, then paste it here" : "Invited by a friend?")
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            PasteButton(payloadType: String.self) { @Sendable texts in
                Task { @MainActor in keep(texts) }
            }
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)
        }
        .padding(.leading, Space.s5)
        .padding(.trailing, Space.s2)
        .padding(.vertical, Space.s2)
        .background(Palette.surface1, in: .capsule)
    }

    private var saved: some View {
        Label {
            Text("Invite saved. Sign in to accept it.").foregroundStyle(Palette.ink)
        } icon: {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.statusUp)
        }
        .font(.topsetHeadline)
        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
    }

    private func keep(_ texts: [String]) {
        let found = texts.contains(where: onPaste)
        paste = found ? .invite : .somethingElse
        if !found { Diagnostics.note("pasted without an invite", area: "friends") }
    }

    /// Whether a link was copied, asked without reading it, so iOS shows no alert.
    private static func clipboardHoldsLink() async -> Bool {
        if ScreenTour.page(in: "signin") == "invite" { return true }
        let link: PartialKeyPath<UIPasteboard.DetectedValues> = \.probableWebURL
        do {
            return try await UIPasteboard.general.detectedPatterns(for: [link]).contains(link)
        } catch {
            Diagnostics.report(error, area: "friends.clipboard")
            return false
        }
    }
}
