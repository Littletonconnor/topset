import Contracts
import DesignSystem
import Store
import StoreKit
import SwiftData
import SwiftUI

/// The one page between signing in and Today: the first week is free, then
/// what it costs. The same page comes back when training stops being paid for.
/// Exporting, feedback, signing out and deleting the account stay open here.
public struct SubscribeScreen: View {
    private let athlete: Athlete
    private let version: String
    private let sync: SyncService
    private let membership: MembershipService
    private let onRoute: (SettingsRoute) -> Void

    @Environment(\.purchase) private var purchase
    @Environment(\.openURL) private var openURL
    @Query(WorkoutQuery.completed()) private var workouts: [Workout]
    @State private var chosen = MembershipRecord.Plan.yearly
    @State private var redeeming = false
    @State private var isWorking = false
    @State private var note: Text?
    @State private var path: [Page] = []

    enum Page: Hashable { case export, feedback, account }

    /// - Parameter onRoute: signing in and out, and the account deleted, which `AppFeature` does.
    public init(
        athlete: Athlete, version: String, sync: SyncService, membership: MembershipService,
        onRoute: @escaping (SettingsRoute) -> Void
    ) {
        self.athlete = athlete
        self.version = version
        self.sync = sync
        self.membership = membership
        self.onRoute = onRoute
    }

    public var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    picture
                    words
                    PlanCards(prices: membership.prices, chosen: $chosen)
                    CodeRow { redeeming = true }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s4)
            }
            .background(Palette.bg)
            .safeAreaBar(edge: .bottom) { dock }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { menu }
            }
            .navigationDestination(for: Page.self, destination: destination)
        }
        // Apple's own sheet takes the code and says what it gives.
        .offerCodeRedemption(isPresented: $redeeming) { _ in Task { await membership.refresh() } }
    }

    private var freeDays: Int? { membership.price(of: chosen)?.freeDays }

    private var picture: some View {
        LiftScene(
            workouts.isEmpty ? "barbell-bench-press" : "deadlift", light: workouts.isEmpty ? .day : .dusk,
            across: workouts.isEmpty ? 0.6 : 0.74, tallest: 180
        )
        .frame(height: 220)
        .overlay(alignment: .topLeading) {
            if !workouts.isEmpty {
                Text("^[\(workouts.count) workout](inflect: true) kept")
                    .font(.topsetTitle2)
                    .padding(Space.s4)
                    .onSky(.dusk)
            }
        }
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: SubscribeText.title(freeDays: freeDays, joined: athlete.createdAt))
                .font(.topsetTitle1)
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: SubscribeText.detail(freeDays: freeDays))
                .foregroundStyle(Palette.ink2)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var dock: some View {
        VStack(spacing: Space.s2) {
            if let note {
                note.font(.topsetFootnote).foregroundStyle(Palette.ink).multilineTextAlignment(.center)
            }
            PrimaryButton(LocalizedStringKey(SubscribeText.button(freeDays: freeDays)), action: subscribe)
                .working(isWorking)
            Text("Renews automatically. Cancel any time in Settings.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
            HStack(spacing: Space.s6) {
                Button("Restore", action: restore)
                Button("Terms") { openURL(AboutScreen.termsURL) }
                Button("Privacy") { openURL(AboutScreen.privacyURL) }
            }
            .font(.topsetFootnote)
            .frame(minHeight: HitTarget.min)
        }
        .disabled(isWorking)
        .padding(.horizontal, Space.s4)
    }

    private var menu: some View {
        MoreMenu {
            Button("Export your training", systemImage: "square.and.arrow.up") { path = [.export] }
            Button("Send feedback", systemImage: "bubble.left") { path = [.feedback] }
            Button("Account", systemImage: "person.crop.circle") { path = [.account] }
        }
    }

    @ViewBuilder
    private func destination(_ page: Page) -> some View {
        switch page {
        case .export: ExportScreen()
        case .feedback: FeedbackScreen(version: version)
        case .account:
            AccountPage(athlete: athlete, needsSignIn: sync.status == .needsSignIn, sync: sync, onRoute: onRoute)
        }
    }

    private func subscribe() {
        work {
            switch await membership.subscribe(to: chosen, with: purchase) {
            case .subscribed, .cancelled: nil
            case .waiting: Text("Waiting for approval. Topset opens once it’s given.")
            case .failed: Text("That didn’t go through. Try again.")
            }
        }
    }

    private func restore() {
        work { await membership.restore() ? nil : Text("No subscription found on this Apple Account.") }
    }

    /// One step with Apple at a time, and what to say after it.
    private func work(_ step: @escaping () async -> Text?) {
        isWorking = true
        note = nil
        Task {
            note = await step()
            isWorking = false
        }
    }
}

/// The page's words, by what Apple still offers this lifter.
enum SubscribeText {
    static func title(freeDays: Int?, joined: Date, now: Date = .now) -> String {
        if let freeDays {
            return freeDays == 7
                ? String(localized: "Your first week is free") : String(localized: "Start for free")
        }
        let days = Calendar.current.dateComponents([.day], from: joined, to: now).day ?? 0
        return String(localized: "Carry on with week \(max(0, days) / 7 + 1)")
    }

    static func detail(freeDays: Int?, now: Date = .now) -> String {
        if let freeDays {
            let first = Calendar.current.date(byAdding: .day, value: freeDays, to: now) ?? now
            return String(localized: "Nothing to pay until \(PlanText.day(first)).")
        }
        return String(localized: "Subscribe to keep training.")
    }

    static func button(freeDays: Int?) -> String {
        guard let freeDays else { return String(localized: "Subscribe") }
        return freeDays == 7
            ? String(localized: "Start my free week") : String(localized: "Start for free")
    }
}
