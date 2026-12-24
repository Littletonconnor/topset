import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A result's page to open, by the result's id.
struct RaceResultRoute: Identifiable, Hashable {
    let id: String
}

/// How a challenge ended, over everything: who won and by how much on the
/// trail, the mountain or two lines, one tap to go again, and Share. Found by id in the phone's
/// copy, from its notification, Today, Friends and Past challenges. Closing it
/// marks the result seen.
public struct RaceResultScreen: View {
    private let resultID: String
    private let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var states: [FriendsState]
    @State private var result: RaceResult?
    /// The friend is still a friend, so it can go again.
    @State private var canRace = false
    @State private var again = Again.offered
    @State private var refusal: String?
    @State private var sharing: ShareMoment?
    /// The faces set off once the page is open.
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
                if let result {
                    page(result)
                } else {
                    RaceResultMissing(older: states.first?.challenges.past.first { $0.id == resultID })
                }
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
        // The status bar too, which reads the window and not the environment.
        .preferredColorScheme(.dark)
        .sheet(item: $sharing) { ShareSheet(moments: [$0]) }
        .onChange(of: states.first?.version, initial: true) { read() }
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            ready = true
        }
        .cue(trigger: ready) { _, _ in result?.outcome == .won ? .challengeWon : nil }
    }

    private func page(_ result: RaceResult) -> some View {
        ZStack(alignment: .top) {
            switch result.kind {
            case .distance, .minutes:
                RaceValley(
                    walkers: result.sides.map {
                        TrailWalker(id: $0.id, metres: $0.arriving(ready).along(result.kind))
                    },
                    me: result.me.id, covered: panelHeight, title: result.title, detail: result.detail
                ) { walker, size in
                    RaceFace(side: walker.id == result.me.id ? result.me : result.friend, size: size)
                }
            case .workouts:
                ClimbScene(sides: result.sides.map { $0.arriving(ready) }, light: .dusk, covered: panelHeight) {
                    RaceWords(title: result.title, detail: result.detail)
                }
            case .lift:
                Palette.bg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: Space.s5) {
                        RaceWords(title: result.title, detail: result.detail)
                        LiftRaceChart(
                            sides: result.sides.map { $0.arriving(ready) }, from: result.from, to: result.to
                        )
                        .padding(.horizontal, Space.s4)
                    }
                    .padding(.bottom, panelHeight)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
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
        Card {
            VStack(spacing: Space.s3) {
                RaceFigures(kind: result.kind, sides: result.sides)
                if let wins = result.wins {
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
                        PrimaryButton(String(localized: "Challenge \(result.friend.firstName) again"), detail: nil) {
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
        result = state.challenges.past.first { $0.id == resultID }
            .flatMap { RaceResult($0, past: state.challenges.past, colors: FriendsWeek.colors(state.tab.people)) }
        canRace = state.tab.people.contains { $0.athleteID == result?.friend.id }
    }

    /// The same again from this week, one tap.
    private func race(_ result: RaceResult) {
        again = .sending
        Task {
            let answer = await sync.startChallenge(
                ChallengeSpecRecord(
                    id: "chl_\(ULID.make())", kind: result.kind.challenge, friendIDs: [result.friend.id],
                    exerciseID: result.kind == .lift ? result.exerciseID : nil,
                    weeks: result.kind == .lift ? result.weeks : nil,
                    starts: result.kind == .lift ? .now : .thisWeek, rematchOf: result.challengeID))
            refusal = RaceText.refusal(answer)
            again = refusal == nil ? .sent : .offered
        }
    }

    private func close() {
        ChallengesBook(context: context).markSeen([resultID])
        dismiss()
    }
}
