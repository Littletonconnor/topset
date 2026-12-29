import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import UIKit

/// Add friends: you under one end of a bar with the other end open, your link as a
/// QR code to scan in person, Share for Messages, and Copy. Messages shows the link's preview, and tapping it
/// opens Topset at "Add Sam as a friend?". Opens from Home, Friends and
/// You › Friends.
/// A lifter with no name yet gives it first, so the link says whose it is.
/// Once there are friends, they're listed here too, each opening their page.
public struct AddFriendsSheet: View {
    private let sync: SyncService
    private let onSignIn: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var copied = 0
    @State private var failed = false
    @State private var asking = false
    /// The link's QR code, drawn once per link rather than on every render.
    @State private var code: (url: String, image: UIImage)?

    public init(sync: SyncService, onSignIn: @escaping () -> Void) {
        self.sync = sync
        self.onSignIn = onSignIn
    }

    private var hasBlocked: Bool { states.first?.tab.blocked?.isEmpty == false }
    private var link: FriendLinkRecord? { states.first?.link }
    private var friends: [FriendRecord] {
        (states.first?.tab.people ?? []).filter { !$0.me }
            .sorted { $0.displayName.localizedCompare($1.displayName) == .orderedAscending }
    }

    public var body: some View {
        if let athlete = athletes.first, athlete.isUnnamed, sync.configuration != nil {
            LinkNameStep(athlete: athlete)
        } else {
            linkPage
        }
    }

    private var linkPage: some View {
        // Sorted once: the page asks for them three times.
        let friends = self.friends
        return NavigationStack {
            Form {
                Section {
                    TrainingTogether().frame(height: 170).listRowInsets(EdgeInsets())
                }
                if let link {
                    linkSection(link)
                } else if sync.configuration == nil {
                    FriendSignIn(onSignIn: onSignIn)
                } else {
                    FriendLinkWaiting()
                }
                if !friends.isEmpty { section(of: friends) }
                FriendPrivacyRows(sync: sync, hasBlocked: hasBlocked)
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle(friends.isEmpty ? "Add friends" : "Friends")
            .navigationBarTitleDisplayMode(.inline)
            .modifier(FriendPageDestinations(sync: sync))
            .toolbar { toolbar }
            .confirmationDialog("Make a new link?", isPresented: $asking, titleVisibility: .visible) {
                Button("Make a new link") { Task { failed = !(await sync.replaceFriendLink()) } }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your old link and QR code stop working. Friends you already have stay.")
            }
            .task {
                guard sync.configuration != nil else { return }
                // A name just given goes up ahead of the link.
                await sync.loadFriendLink()
            }
            .cue(.success, trigger: copied)
            .task(id: link?.url) { await drawCode() }
            .modifier(FriendLinkPicture(sync: sync, link: link))
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .close) { dismiss() }
        }
        if link != nil {
            ToolbarItem(placement: .primaryAction) {
                MoreMenu {
                    Button("Make a new link", systemImage: "arrow.triangle.2.circlepath") { asking = true }
                }
            }
        }
    }

    private func section(of friends: [FriendRecord]) -> some View {
        let colors = FriendsWeek.colors(states.first?.tab.people ?? [])
        return Section("Your friends") {
            ForEach(friends) { person in
                // By value, as the page's own links are: a link that holds its screen would stay on top of theirs.
                NavigationLink(value: FriendPageRoute(friendID: person.athleteID)) {
                    FriendListRow(person: person, color: colors[person.athleteID])
                }
            }
        }
    }

    private func linkSection(_ link: FriendLinkRecord) -> some View {
        Section {
            VStack(spacing: Space.s4) {
                picture(of: link)
                Text("Friends scan this with their iPhone camera, or tap your link in Messages.")
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.center)
                PrimaryShareLink("Share your link", item: link.url)
                Button(copied > 0 ? "Copied" : "Copy link", systemImage: "doc.on.doc") {
                    UIPasteboard.general.string = link.url
                    copied += 1
                }
                .buttonStyle(.pill)
                if failed {
                    Text("Couldn’t make a new link. Check your connection and try again.")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Space.s3)
        } footer: {
            Text(verbatim: Self.linkNote(states.first?.knownSharing))
        }
    }

    /// The code on its white card, which is there from the first frame so nothing moves when the code is drawn.
    private func picture(of link: FriendLinkRecord) -> some View {
        Group {
            if let code, code.url == link.url {
                Image(uiImage: code.image).interpolation(.none).resizable().scaledToFit()
            } else {
                Color.clear
            }
        }
        .frame(width: 200, height: 200)
        .padding(Space.s3)
        .background(.white, in: .rect(cornerRadius: Radius.md))
        .accessibilityLabel("QR code of your friend link")
    }

    /// What whoever adds you will see, said before the link goes out.
    static func linkNote(_ sharing: FriendSharingRecord?) -> String {
        sharing?.strength ?? true
            ? String(
                localized:
                    "Anyone with your link can add you. Friends see your workouts and weights. Choose what they see below."
            )
            : String(localized: "Anyone with your link can add you. Friends see only what you choose below.")
    }

    private func drawCode() async {
        guard let url = link?.url, code?.url != url, let image = await QRCode.shared.image(for: url), !Task.isCancelled
        else {
            return
        }
        code = (url, image)
    }
}

/// An account comes first: friends see each other through it.
private struct FriendSignIn: View {
    let onSignIn: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Sign in to add friends")
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink)
                Text("Friends see each other’s training through your Topset account. Everything you’ve logged stays.")
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink2)
                CardButton("Sign in") {
                    dismiss()
                    onSignIn()
                }
            }
            .padding(.vertical, Space.s2)
        }
    }
}

/// Before the link has come down: where it will be.
private struct FriendLinkWaiting: View {
    var body: some View {
        Section {
            VStack(spacing: Space.s3) {
                Image(systemName: "qrcode")
                    .font(.topsetSymbolEmpty)
                    .foregroundStyle(Palette.ink3)
                    .accessibilityHidden(true)
                Text("Your link and QR code appear here once you’re online.")
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Space.s5)
        }
    }
}
