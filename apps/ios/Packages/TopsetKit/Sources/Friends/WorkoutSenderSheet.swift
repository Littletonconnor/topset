import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// "Ask Sam to be friends?", opened by the link of a workout Sam sent. A workout can be posted where anyone finds
/// it, so opening one never makes a friend: Sam answers on Today. Looking Sam up and asking need the server, so
/// both show the loader.
public struct WorkoutSenderSheet: View {
    private let code: String
    private let sync: SyncService
    private let onSignIn: () -> Void
    private let onFriends: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.modelContext) private var context
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var lookup: SyncService.SenderLookup?
    @State private var asking = false
    @State private var failed = false
    /// Asking the lifter's name before the sender reads who wants to add them.
    @State private var naming = false

    /// - Parameters:
    ///   - code: the code from the workout's link.
    ///   - onFriends: opens Today, where Friends shows a sender who is a friend already.
    public init(code: String, sync: SyncService, onSignIn: @escaping () -> Void, onFriends: @escaping () -> Void) {
        self.code = code
        self.sync = sync
        self.onSignIn = onSignIn
        self.onFriends = onFriends
    }

    public var body: some View {
        NavigationStack {
            Group {
                if naming, let athlete = athletes.first, let sender {
                    FirstNameAsk(
                        detail: String(localized: "\(sender.firstName) sees it when you ask."),
                        button: String(localized: "Ask \(sender.firstName)")
                    ) { given in
                        Profile(context: context).setName(given, for: athlete)
                        naming = false
                        Task { await ask() }
                    }
                } else {
                    // Larger text scrolls instead of being cut short.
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
            TrainingTogether(friend: sender.map { .init(id: code, name: $0.firstName) })
                // The sender takes their place once the link says who they are.
                .id(sender == nil)
                .frame(minHeight: 90, maxHeight: 170)
                .clipShape(.rect(cornerRadius: Radius.xl))
            Spacer(minLength: 0)
            content
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s5)
    }

    /// Who sent it, unless the lifter did.
    private var sender: WorkoutSenderRecord? {
        guard case .found(let sender) = lookup, sender.standing != .me else { return nil }
        return sender
    }

    @ViewBuilder
    private var content: some View {
        switch lookup {
        case nil: StackLoader()
        case .found(let sender): found(sender)
        case .dead:
            InviteMessage(
                "link", title: "This link no longer works",
                detail: "Ask your friend to send the workout again.")
        case .needsAccount:
            InviteMessage(
                "person.crop.circle", title: "Sign in to add friends",
                detail: "Friends see each other’s training through a Topset account. Everything you’ve logged stays.")
            PrimaryButton("Sign in") {
                dismiss()
                onSignIn()
            }
        case .offline:
            InviteMessage(
                "wifi.slash", title: "Can’t reach Topset",
                detail: "Asking a friend needs a connection. Try again once you’re online.")
            PrimaryButton("Try again") { Task { await look() } }
        }
    }

    @ViewBuilder
    private func found(_ sender: WorkoutSenderRecord) -> some View {
        switch sender.standing {
        case .me:
            InviteMessage(
                "square.and.arrow.up", title: "You sent this workout",
                detail: "A friend who opens it can ask to train with you.")
            PrimaryButton("Done") { dismiss() }
        case .friend:
            InviteMessage(
                nil, title: "You and \(sender.firstName) are friends",
                detail: "Their week and workouts show under Friends on Today.")
            PrimaryButton("Open Friends") {
                dismiss()
                onFriends()
            }
        case .asked:
            InviteMessage(nil, title: "You asked \(sender.firstName)", detail: Self.detail(sender))
            PrimaryButton("Done") { dismiss() }
        case .stranger:
            InviteMessage(nil, title: "Ask \(sender.firstName) to be friends?", detail: Self.detail(sender))
            if failed {
                Text("Couldn’t ask them just now. Check your connection and try again.")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .multilineTextAlignment(.center)
            }
            VStack(spacing: Space.s2) {
                PrimaryButton("Ask \(sender.firstName)", detail: nil) {
                    if athletes.first?.isUnnamed == true { naming = true } else { Task { await ask() } }
                }
                .working(asking)
                SecondaryButton("Not now") { dismiss() }
            }
        }
    }

    static func detail(_ sender: WorkoutSenderRecord) -> String {
        String(localized: "You’ll see each other’s workouts once \(sender.firstName) says yes.")
    }

    private func look() async {
        lookup = nil
        let watch = Stopwatch()
        let answer = await sync.workoutSender(code: code)
        lookup = answer
        // With no signal the sheet says so, and no code can make that faster.
        if case .offline = answer { return }
        Diagnostics.timing("workout link opened", area: "friends", watch.wait(budget: Budget.answer))
    }

    private func ask() async {
        guard let sender else { return }
        asking = true
        failed = !(await sync.askWorkoutSender(code: code))
        asking = false
        if !failed { lookup = .found(WorkoutSenderRecord(firstName: sender.firstName, standing: .asked)) }
    }
}
