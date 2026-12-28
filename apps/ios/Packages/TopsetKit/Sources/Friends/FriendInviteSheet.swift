import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// "Add Sam as a friend?", opened by a friend link or QR code: you
/// throw Sam the ball. Looking the link up and adding need the server, so this is one of the few waits that
/// shows the loader. Once added, Friends on Today shows Sam.
public struct FriendInviteSheet: View {
    private let code: String
    private let sync: SyncService
    private let onSignIn: () -> Void
    private let onAdded: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var lookup: SyncService.InviteLookup?
    @State private var adding = false
    @State private var failed = false
    /// Asking the lifter's name before they join, so the friend hears who did.
    @State private var naming = false

    /// - Parameters:
    ///   - code: the code from the link, as typed in it; the server reads O as 0 and I or L as 1.
    ///   - onAdded: opens Today, where Friends now shows, once the friend is added.
    public init(code: String, sync: SyncService, onSignIn: @escaping () -> Void, onAdded: @escaping () -> Void) {
        self.code = code
        self.sync = sync
        self.onSignIn = onSignIn
        self.onAdded = onAdded
    }

    public var body: some View {
        NavigationStack {
            // Larger text scrolls instead of being cut short.
            Group {
                if naming, let athlete = athletes.first, let coming {
                    let name = FriendsText.firstName(coming.name)
                    FirstNameAsk(
                        detail: String(localized: "\(name) sees it when you join."),
                        button: String(localized: "Add \(name)")
                    ) { given in
                        Profile(context: context).setName(given, for: athlete)
                        naming = false
                        Task { await add() }
                    }
                } else {
                    ViewThatFits(in: .vertical) {
                        page
                        ScrollView { page }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .task { await look() }
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
    }

    private var page: some View {
        VStack(spacing: Space.s4) {
            TrainingTogether(friend: coming)
                // The friend takes their place once the link says who they are.
                .id(coming?.id)
                .frame(minHeight: 90, maxHeight: 170)
                .clipShape(.rect(cornerRadius: Radius.xl))
            Spacer(minLength: 0)
            content
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s5)
    }

    private var coming: TrainingTogether.Friend? {
        guard case .found(let invite) = lookup else { return nil }
        return TrainingTogether.Friend(id: invite.athleteID, name: invite.displayName)
    }

    @ViewBuilder
    private var content: some View {
        switch lookup {
        case nil:
            StackLoader()
        case .found(let invite) where invite.alreadyFriends:
            message(
                "person.2", title: "You and \(invite.displayName) are friends",
                detail: "Their week and workouts show under Friends on Today.")
            PrimaryButton("Open Friends") { done() }
        case .found(let invite):
            message(
                nil, title: "Add \(invite.displayName) as a friend?",
                detail:
                    Self.detail(sharesWeights: FriendsState.nextFriendSeesWeights(states.first)))
            if failed {
                Text("Couldn’t add them just now. Check your connection and try again.")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.center)
            }
            PrimaryButton("Add \(FriendsText.firstName(invite.displayName))", detail: nil) { join() }
                .working(adding)
        case .dead:
            message(
                "link", title: "This link no longer works",
                detail: "Ask your friend to share their link again from Friends.")
        case .needsAccount:
            message(
                "person.crop.circle", title: "Sign in to add friends",
                detail: "Friends see each other’s training through a Topset account. Everything you’ve logged stays.")
            PrimaryButton("Sign in") {
                dismiss()
                onSignIn()
            }
        case .offline:
            message(
                "wifi.slash", title: "Can’t reach Topset",
                detail: "Adding a friend needs a connection. Try again once you’re online.")
            PrimaryButton("Try again") { Task { await look() } }
        }
    }

    static func detail(sharesWeights: Bool) -> String {
        sharesWeights
            ? String(
                localized:
                    "You’ll see each other’s workouts and weights. Choose what friends see any time in What friends see."
            )
            : String(
                localized:
                    "They’ll see what you chose in What friends see, and you’ll see what they share."
            )
    }

    private func message(_ symbol: String?, title: String, detail: String) -> some View {
        VStack(spacing: Space.s2) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.topsetSymbolEmpty)
                    .foregroundStyle(Palette.ink2)
                    .accessibilityHidden(true)
            }
            Text(verbatim: title)
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
            Text(verbatim: detail)
                .font(.topsetCallout)
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

}

extension FriendInviteSheet {
    private func look() async {
        lookup = nil
        let watch = Stopwatch()
        let answer = await sync.friendInvite(code: code)
        lookup = answer
        // With no signal the sheet says so, and no code can make that faster.
        if case .offline = answer { return }
        Diagnostics.timing("friend link opened", area: "friends", watch.wait(budget: Budget.answer))
    }

    private func join() {
        if athletes.first?.isUnnamed == true { naming = true } else { Task { await add() } }
    }

    private func add() async {
        adding = true
        failed = false
        // Read before the friend is on the phone: what the sheet said is what happens.
        let turnsOnWeights = states.first?.holdsWeightsBack ?? false
        let friend = await sync.acceptFriend(code: code)
        adding = false
        guard friend != nil else {
            failed = true
            return
        }
        if turnsOnWeights {
            FriendsBook(context: context).shareWeights()
            sync.schedule()
        }
        done()
    }

    private func done() {
        dismiss()
        onAdded()
    }
}
