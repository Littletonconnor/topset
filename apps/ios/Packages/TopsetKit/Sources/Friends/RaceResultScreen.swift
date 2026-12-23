import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A result's page to open, by the result's id.
struct RaceResultRoute: Identifiable, Hashable {
    let id: String
}

/// How a race ended, over everything: who won and by how much on the trail or
/// on two bars, one tap to go again, and Share. Found by id in the phone's
/// copy, from its notification, Today, Friends and Past races. Closing it
/// marks the result seen.
public struct RaceResultScreen: View {
    private let resultID: String
    private let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var result: RaceResult?
    /// The friend is still a friend, so the race can go again.
    @State private var canRace = false
    @State private var again = Again.offered
    @State private var refusal: String?
    @State private var sharing: ShareMoment?
    /// The plates go on and the faces walk out once the page is open.
    @State private var ready = false
    @State private var panelHeight: CGFloat = 240

    private enum Again { case offered, sending, sent }

    public init(resultID: String, sync: SyncService) {
        self.resultID = resultID
        self.sync = sync
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let result { page(result) } else { missing }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close, action: close) }
                if let result {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Share", systemImage: "square.and.arrow.up") { sharing = result.share }
                    }
                }
            }
        }
        .pageWidth()
        .environment(\.colorScheme, .dark)
        .sheet(item: $sharing) { ShareSheet(moments: [$0]) }
        .onChange(of: states.first?.version, initial: true) { read() }
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            ready = true
        }
        .cue(trigger: ready) { _, _ in result?.outcome == .won ? .challengeWon : nil }
    }

    /// A notification can open before the sync that brings its result, and an
    /// older kind of challenge has no page.
    private var missing: some View {
        let older = states.first?.challenges.past.first { $0.id == resultID }
        return ContentUnavailableView(
            older.map { LocalizedStringKey(ChallengeText.outcome($0)) } ?? "Result on its way",
            systemImage: "flag.checkered",
            description: Text(
                verbatim: older.map(ChallengeText.what) ?? String(localized: "It shows here once Topset syncs.")))
    }

    private func page(_ result: RaceResult) -> some View {
        ZStack(alignment: .top) {
            switch result.kind {
            case .distance:
                TrailValley(
                    walkers: [result.me, result.friend].map {
                        TrailWalker(id: $0.id, metres: $0.arriving(ready).metres)
                    },
                    me: result.me.id, light: .dusk, covered: panelHeight
                ) { walker, size in
                    RaceFace(side: walker.id == result.me.id ? result.me : result.friend, size: size)
                }
                .ignoresSafeArea()
            case .workouts:
                Palette.bg.ignoresSafeArea()
                VStack(spacing: Space.s4) {
                    ForEach([result.me, result.friend]) { side in
                        LoadedBar(plates: side.arriving(ready).plates, planned: side.planned, leading: 60).frame(
                            height: 180)
                    }
                }
                .padding(.top, 130)
                .accessibilityHidden(true)
            }
            VStack(spacing: Space.s1) {
                Text(verbatim: result.title).font(.topsetLargeTitle)
                Text(verbatim: result.detail).font(.topsetBody)
            }
            .foregroundStyle(Palette.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Space.s4)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .bottom) {
            panel(result)
                .padding(.horizontal, Space.s3)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    panelHeight = $0 + Space.s6
                }
        }
    }

    private func panel(_ result: RaceResult) -> some View {
        let winner = result.outcome == .won ? result.me.id : result.friend.id
        return Card {
            VStack(spacing: Space.s3) {
                if result.kind == .distance {
                    RaceDistances(
                        sides: [result.me, result.friend], details: result.wins.map { [winner: $0] } ?? [:])
                } else if let wins = result.wins {
                    Text(verbatim: wins).font(.topsetHeadline).foregroundStyle(Palette.ink)
                }
                if let refusal {
                    Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.attention)
                }
                if canRace {
                    if again == .sent {
                        Label("\(result.friend.firstName) has your invite", systemImage: "checkmark")
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                            .frame(minHeight: HitTarget.button)
                    } else {
                        PrimaryButton(String(localized: "Race \(result.friend.firstName) again"), detail: nil) {
                            race(result)
                        }
                        .working(again == .sending)
                    }
                }
                SecondaryButton("Done", action: close)
            }
        }
    }

    private func read() {
        guard let state = states.first else { return }
        let week = FriendsWeek(tab: state.tab, own: OwnWeek(), monday: FriendsWeek.monday())
        result = state.challenges.past.first { $0.id == resultID }
            .flatMap { RaceResult($0, past: state.challenges.past, week: week) }
        canRace = state.tab.people.contains { $0.athleteID == result?.friend.id }
    }

    /// The same race over the week we are in, one tap.
    private func race(_ result: RaceResult) {
        again = .sending
        Task {
            let answer = await sync.startChallenge(
                ChallengeSpecRecord(
                    id: "chl_\(ULID.make())", kind: result.kind.challenge, friendIDs: [result.friend.id],
                    starts: .thisWeek, rematchOf: result.challengeID))
            refusal = RaceText.refusal(answer)
            again = refusal == nil ? .sent : .offered
        }
    }

    private func close() {
        ChallengesBook(context: context).markSeen([resultID])
        dismiss()
    }
}
