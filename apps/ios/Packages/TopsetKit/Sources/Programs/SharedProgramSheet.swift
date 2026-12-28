import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A friend's program, opened from their link: read it, swap what you like and start your own copy. Looking
/// the link up needs the server, so this is one of the few waits that shows the loader; starting doesn't.
public struct SharedProgramSheet: View {
    private let code: String
    private let sync: SyncService
    private let onSignIn: () -> Void
    private let onOpen: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var state = Phase.loading
    @State private var path: [String] = []
    /// The day they picked to start, while their first name is asked.
    @State private var startDay: Date?
    @State private var naming = false
    /// The friend's own exercises, known to the app only while the page shows unless the lifter starts.
    @State private var borrowed: Set<String> = []

    private enum Phase {
        case loading
        case page(SharedProgramRecord, PlanDraft, ReadyProgram.Input)
        /// The lifter already runs it, or it is their own link.
        case mine(SharedProgramRecord)
        case dead, needsAccount, offline
    }

    /// - Parameters:
    ///   - code: the code from the link, as typed in it.
    ///   - onOpen: opens Train, where the program now runs.
    public init(code: String, sync: SyncService, onSignIn: @escaping () -> Void, onOpen: @escaping () -> Void) {
        self.code = code
        self.sync = sync
        self.onSignIn = onSignIn
        self.onOpen = onOpen
    }

    public var body: some View {
        NavigationStack(path: $path) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Palette.bg)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
                .navigationDestination(for: String.self) { day in
                    if case .page(_, let draft, let input) = state {
                        ReadyDayScreen(draft: draft, dayKey: day, input: input)
                    }
                }
        }
        .task { await look() }
        .asksFirstName(
            isPresented: $naming,
            detail: sender.map { String(localized: "\($0) sees it when you join.") } ?? FirstNameAsk.onLink
        ) { name in
            if let athlete = athletes.first { Profile(context: context).setName(name, for: athlete) }
        } then: {
            if case .page(let shared, let draft, _) = state, let startDay { start(shared, draft, on: startDay) }
        }
        .onDisappear { Catalog.unregister(borrowed) }
    }

    @ViewBuilder private var content: some View {
        switch state {
        case .loading:
            StackLoader()
        case .page(let shared, let draft, _):
            SharedProgramPage(
                shared: shared, draft: draft, onDay: { path.append($0) }, onStart: { start(shared, draft, on: $0) })
        case .mine(let shared):
            message(
                "person.2", title: "You already have \(shared.plan.name)",
                detail: "It’s on Train, with the friends who run it with you."
            ) {
                PrimaryButton("Open Train") { done() }
            }
        case .dead:
            message(
                "link", title: "This link no longer works", detail: "Ask your friend to send their program again."
            ) {}
        case .needsAccount:
            message(
                "person.crop.circle", title: "Sign in to train with a friend",
                detail: "You see each other’s week through a Topset account. Everything you’ve logged stays."
            ) {
                PrimaryButton("Sign in") {
                    dismiss()
                    onSignIn()
                }
            }
        case .offline:
            message(
                "wifi.slash", title: "Can’t reach Topset",
                detail: "Opening a friend’s program needs a connection. Try again once you’re online."
            ) {
                PrimaryButton("Try again") { Task { await look() } }
            }
        }
    }

    private func look() async {
        state = .loading
        let watch = Stopwatch()
        let answer = await sync.sharedProgram(code: code)
        if case .offline = answer {
        } else {
            Diagnostics.timing("shared link opened", area: "programs", watch.wait(budget: Budget.answer))
        }
        switch answer {
        case .dead: state = .dead
        case .needsAccount: state = .needsAccount
        case .offline: state = .offline
        case .found(let shared) where isMine(shared): state = .mine(shared)
        case .found(let shared): await open(shared)
        }
    }

    private func isMine(_ shared: SharedProgramRecord) -> Bool {
        guard let id = shared.ownProgramID else { return false }
        let programs = Diagnostics.attempt { try context.fetch(ProgramQuery.all()) } ?? []
        return programs.contains { $0.id == id && ($0.isInUse || $0.hasLink) }
    }

    /// Lays the program out for this lifter, with the lifts their gym can't load already swapped.
    private func open(_ shared: SharedProgramRecord) async {
        borrowed.formUnion(Catalog.lend(shared.exercises))
        let input = ReadyProgram.Input(athlete: athletes.first)
        let draft = PlanDraft(
            plan: shared.plan, original: nil, experience: athletes.first?.experience ?? .intermediate,
            startingLoad: { [context] id in ExerciseStatsQuery.stats(for: id, in: context)?.nextLoadLb })
        let plan = shared.plan
        let swaps = await Task.detached { plan.swaps(toFit: input) }.value
        for swap in swaps { draft.swap(swap.slotKey, to: swap.exercise) }
        state = .page(shared, draft, input)
    }

    /// The friend who sent it: "Connor".
    private var sender: String? {
        guard case .page(let shared, _, _) = state else { return nil }
        return shared.displayName.split(separator: " ").first.map(String.init)
    }

    private func start(_ shared: SharedProgramRecord, _ draft: PlanDraft, on date: Date) {
        // Running it with them makes the two friends, so they hear who joined.
        guard shared.full || athletes.first?.isUnnamed != true else {
            startDay = date
            naming = true
            return
        }
        borrowed = []
        let friends = FriendsBook(context: context)
        // Read before the friend is on the phone: what the page said is what happens.
        let turnsOnWeights = !shared.full && friends.state()?.holdsWeightsBack == true
        ProgramBook(context: context).startTogether(
            draft.plan, from: shared, code: shared.full ? nil : code, startOn: date)
        if turnsOnWeights { friends.shareWeights() }
        sync.schedule(after: .zero)
        done()
    }

    private func done() {
        dismiss()
        onOpen()
    }
}

extension SharedProgramSheet {
    private func message(
        _ symbol: String, title: LocalizedStringKey, detail: LocalizedStringKey,
        @ViewBuilder action: () -> some View
    ) -> some View {
        VStack(spacing: Space.s4) {
            VStack(spacing: Space.s2) {
                Image(systemName: symbol).font(.topsetSymbolEmpty).foregroundStyle(Palette.ink2)
                    .accessibilityHidden(true)
                Text(title).font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(detail).font(.topsetCallout).foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            .accessibilityElement(children: .combine)
            action()
        }
        .padding(.horizontal, Space.s4)
    }
}
