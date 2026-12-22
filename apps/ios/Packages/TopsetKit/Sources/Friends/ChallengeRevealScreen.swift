import Contracts
import DesignSystem
import Store
import SwiftUI

/// A challenge's result, as a page of its own: the days everyone trained fill
/// in one by one, then the scores and who won land together, with the trophy
/// it earned and the finished-workout chime for a win; a day someone trained
/// taps lightly as it fills. Each kind ends its own way: a race shows third,
/// second and first before the rest, a duel's paces grow as bars, a goal fills
/// one bar for everyone, and a season adds its weeks and awards. Outside a
/// race the reader's own line comes first. Rematch starts the same challenge again on Monday; Share sends
/// the result as a card that names nobody else. A tap anywhere skips to the
/// end; with Reduce Motion it opens already landed.
struct ChallengeRevealScreen: View {
    let onRematch: (() -> Void)?
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var text: ChallengeRevealText
    @State private var season: SeasonRecapText?
    /// A race's top places shown so far, third first.
    @State private var placed = 0
    /// Days filled so far, left to right.
    @State private var step = 0
    @State private var landed = false
    @State private var sharing: ShareMoment?

    /// Time between one day filling and the next.
    private static let dayPause = Duration.milliseconds(140)
    /// Time between one place of a race's podium and the next.
    private static let placePause = Duration.milliseconds(250)
    private static let podium = 3

    /// - Parameter past: every result on the phone, for a season's weeks.
    init(
        result: ChallengeResultRecord, past: [ChallengeResultRecord], onRematch: (() -> Void)?,
        onDone: @escaping () -> Void
    ) {
        self.onRematch = onRematch
        self.onDone = onDone
        _text = State(initialValue: ChallengeRevealText(result))
        _season = State(initialValue: SeasonRecapText(result, past: past))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Space.s5) {
                    header
                    Card {
                        VStack(spacing: Space.s4) {
                            if let together = text.together {
                                ChallengeTogetherBar(together: together, landed: landed)
                            }
                            ForEach(text.lines) { line in
                                ChallengeRevealRow(
                                    line: line, letters: text.letters, step: step, landed: landed,
                                    shown: landed || placeShown(line))
                            }
                        }
                    }
                    if landed, !text.trophies.isEmpty { trophies }
                    if landed, let season { SeasonRecapCard(recap: season).motionTransition(.fade) }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
                .contentShape(.rect)
                .onTapGesture { skip() }
            }
            .background(Palette.bg)
            .safeAreaBar(edge: .bottom) {
                actions
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close, action: onDone)
                }
                if !text.won {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Share", systemImage: "square.and.arrow.up") { sharing = text.share }
                    }
                }
            }
            .sheet(item: $sharing) { moment in ShareSheet(moments: [moment]) }
        }
        .task { await reveal() }
        .cue(trigger: step) { _, now in !landed && anyoneTrained(day: now - 1) ? .lightTap : nil }
        .cue(trigger: landed) { _, now in now && text.won ? .challengeWon : nil }
    }

    /// A race's top three show their place one by one, third first, before the rest land.
    private func placeShown(_ line: ChallengeRevealText.Line) -> Bool {
        guard let place = line.place, place <= Self.podium else { return false }
        return place > Self.podium - placed
    }

    /// Someone trained on this day of the challenge, counted from 0.
    private func anyoneTrained(day: Int) -> Bool {
        text.lines.contains { line in
            guard let days = line.days, days.indices.contains(day) else { return false }
            return days[day]
        }
    }

    /// A tap anywhere on the page jumps to the end.
    private func skip() {
        guard !landed else { return }
        Motion.animate(.layout) {
            step = text.letters.count
            landed = true
        }
    }

    /// Plays the days in, then lands the scores and the headline; all at once with Reduce Motion.
    private func reveal() async {
        let days = text.letters.count
        guard !reduceMotion, !landed else {
            step = days
            landed = true
            return
        }
        for day in 0..<days {
            try? await Task.sleep(for: Self.dayPause)
            guard !landed else { return }
            Motion.animate(.tap) { step = day + 1 }
        }
        if text.ending == .race {
            for place in 1...Self.podium {
                try? await Task.sleep(for: Self.placePause)
                guard !landed else { return }
                Motion.animate(.fade) { placed = place }
            }
        }
        try? await Task.sleep(for: Self.dayPause * 2)
        guard !landed else { return }
        Motion.animate(.layout) { landed = true }
    }
}

extension ChallengeRevealScreen {
    /// After a win, Share leads and Rematch follows; after a loss or a tie,
    /// Rematch leads. A result with no rematch closes with Done.
    @ViewBuilder
    var actions: some View {
        VStack(spacing: Space.s2) {
            if text.won {
                PrimaryButton("Share", systemImage: "square.and.arrow.up") { sharing = text.share }
                if let onRematch {
                    SecondaryButton("Rematch Monday", systemImage: "arrow.triangle.2.circlepath", action: onRematch)
                }
            } else if let onRematch {
                PrimaryButton("Rematch Monday", systemImage: "arrow.triangle.2.circlepath", action: onRematch)
            } else {
                PrimaryButton("Done", action: onDone)
            }
        }
        // The dock stays small enough to read the result above it.
        .inFixedShape()
    }

    var header: some View {
        VStack(spacing: Space.s2) {
            Text(verbatim: text.kicker)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            Image(systemName: text.trophies.first.map(ChallengeText.trophySymbol) ?? "flag.checkered")
                .font(.topsetSymbolEmpty.weight(.semibold))
                .foregroundStyle(Palette.ink)
                .frame(width: 76, height: 76)
                .background(Palette.track, in: .circle)
                .scaleEffect(landed ? 1 : 0.6)
                .opacity(landed ? 1 : 0)
                .motion(.enter, value: landed)
                .accessibilityHidden(true)
            Text(verbatim: text.headline)
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
                .opacity(landed ? 1 : 0)
                .motion(.fade, value: landed)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.top, Space.s4)
    }

    var trophies: some View {
        VStack(spacing: Space.s2) {
            ForEach(text.trophies, id: \.self) { trophy in
                Label(ChallengeText.trophyName(trophy), systemImage: ChallengeText.trophySymbol(trophy))
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink)
            }
        }
        .motionTransition(.fade)
    }
}
