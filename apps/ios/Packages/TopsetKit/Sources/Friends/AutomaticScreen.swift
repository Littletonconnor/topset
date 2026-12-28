import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One of the challenges that start themselves, pushed from its card and its row.
struct AutomaticRoute: Hashable {
    let kind: Automatic.Kind
}

/// This week or month of a challenge that starts itself: how the lifter stands in the sky, everyone in the
/// picture, and one panel with each person's figure, the weeks they have won this month and what moves the lifter.
struct AutomaticScreen: View {
    let kind: Automatic.Kind
    let sync: SyncService
    let start: RaceStarts

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.liveBarShown) private var liveBarShown
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var states: [FriendsState]
    @State private var automatic: Automatic?
    @State private var covered: CGFloat = 260
    /// The faces set off once the page is open.
    @State private var ready = false

    var body: some View {
        Group {
            if let automatic {
                if typeSize.isAccessibilitySize { scrolled(automatic) } else { scene(automatic) }
            } else {
                Color.clear
            }
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                MoreMenu { Button("Turn off", systemImage: "xmark", action: turnOff) }
            }
        }
        .onChange(of: states.first?.version, initial: true) { read() }
        .task { await sync.refreshAutomatic() }
        .task {
            try? await Task.sleep(for: .milliseconds(300))
            ready = true
        }
    }

    private func scene(_ automatic: Automatic) -> some View {
        let light = TrailLight(at: .now)
        return RaceScene(
            kind: automatic.picture, sides: automatic.pictured, game: automatic.game, ready: ready, light: light,
            covered: covered
        ) {
            title(automatic, centred: true).trailInk(light).padding(.horizontal, Space.s4)
        }
        .picturePanel(covered: $covered) { Card { panel(automatic, inPanel: true) } }
    }

    /// Words this large leave no sky for a picture between them.
    private func scrolled(_ automatic: Automatic) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                title(automatic, centred: false)
                RacePicture(kind: automatic.picture, sides: automatic.pictured, game: automatic.game, ready: ready)
                    .frame(height: 200)
                    .cardSurface()
                    .clipShape(.rect(cornerRadius: Radius.xl))
                Card { panel(automatic, inPanel: false) }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
    }

    private func title(_ automatic: Automatic, centred: Bool) -> some View {
        let today = LocalDate.string(for: .now)
        return VStack(alignment: centred ? .center : .leading, spacing: Space.s1) {
            Text(verbatim: AutomaticText.detail(automatic, today: today)).font(.topsetFootnote)
            Text(verbatim: AutomaticText.title(automatic, today: today)).font(.topsetTitle1)
        }
        .multilineTextAlignment(centred ? .center : .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func panel(_ automatic: Automatic, inPanel: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            AutomaticPeople(automatic: automatic, inPanel: inPanel)
            if let now = automatic.challenge.now, now.standings.contains(where: { $0.weeksWon > 0 }) {
                HStack(spacing: Space.s2) {
                    AutomaticPlate(kind: automatic.kind, size: 18)
                    Text(verbatim: AutomaticText.weekWon(now)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .accessibilityHidden(true)
            }
            if let last = AutomaticText.last(automatic) {
                Text(verbatim: last).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            if !liveBarShown { button }
        }
    }

    @ViewBuilder
    private var button: some View {
        switch kind {
        case .plan, .newBests: CardButton("Start workout", systemImage: "play.fill", action: start.workout)
        case .miles: CardButton("Start a walk or run", systemImage: "figure.walk", action: start.cardio)
        case .minutes: CardButton("Start cardio", systemImage: "figure.mixed.cardio", action: start.cardio)
        case .fastestMile: CardButton("Start a run", systemImage: "figure.run", action: start.cardio)
        }
    }

    private func read() {
        guard let state = states.first, let challenge = state.automatic[kind], challenge.now != nil else { return }
        automatic = Automatic(challenge: challenge, colors: FriendsWeek.colors(state.tab.people))
    }

    private func turnOff() {
        AutomaticBook(context: context).set(kind, on: false)
        sync.schedule()
        dismiss()
    }
}

/// Everyone in it, the best first: their place, their face, a small plate for each week won this month and their figure.
private struct AutomaticPeople: View {
    let automatic: Automatic
    /// In a card over a picture, so a long list scrolls inside it.
    let inPanel: Bool

    @ScaledMetric(relativeTo: .body) private var rowHeight: CGFloat = 44
    /// Half a row shows that there are more.
    private static let shown = 4.5

    var body: some View {
        if inPanel, Double(automatic.standings.count) > Self.shown {
            ScrollView { list }.frame(height: min(rowHeight * Self.shown, 260)).scrollIndicators(.visible)
        } else {
            list
        }
    }

    private var list: some View {
        let sides = automatic.sides
        return VStack(spacing: 0) {
            ForEach(automatic.standings) { standing in
                HStack(spacing: Space.s3) {
                    Text(verbatim: standing.place.map { "\($0)" } ?? "")
                        .font(.topsetHeadline)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                        .frame(minWidth: Space.s4)
                    if let side = sides.first(where: { $0.id == standing.id }) { RaceFace(side: side, size: 32) }
                    SideBySide {
                        Text(
                            verbatim: standing.me
                                ? String(localized: "You") : FriendsText.firstName(standing.displayName)
                        )
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                    } trailing: {
                        HStack(spacing: Space.s2) {
                            HStack(spacing: 3) {
                                ForEach(0..<standing.weeksWon, id: \.self) { _ in
                                    AutomaticPlate(kind: automatic.kind, size: 20)
                                }
                            }
                            Text(verbatim: AutomaticText.figure(standing, automatic.kind))
                                .font(.topsetBody)
                                .monospacedDigit()
                                .foregroundStyle(Palette.ink2)
                        }
                    }
                    .maxLines(1)
                }
                .frame(minHeight: rowHeight)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: AutomaticText.spoken(standing, automatic.kind)))
            }
        }
    }
}
