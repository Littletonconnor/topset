import Contracts
import DesignSystem
import SwiftUI

/// The trophy a challenge gave, over everything: whoever won it in the cup, in front of the plate in the sky,
/// with small plates falling round it. A tap on the cup plays it again. Under it, which trophy it is for the lifter
/// and how far off the lead that leaves them, or how often the friend has won, then the buttons.
struct TrophyWonPage<Buttons: View>: View {
    let won: TrophyWon
    let leaders: Leaders?
    let light: TrailLight
    @ViewBuilder let buttons: () -> Buttons

    @Environment(\.dynamicTypeSize) private var typeSize
    /// How many times it has been played again.
    @State private var replays = 0

    var body: some View {
        ScrollView {
            VStack(spacing: Space.s6) {
                VStack(spacing: Space.s1) {
                    Text(verbatim: won.title).font(.topsetLargeTitle).accessibilityAddTraits(.isHeader)
                    if let who = won.who { Text(verbatim: who).font(.topsetTitle3) }
                    if let detail = won.detail {
                        Text(verbatim: detail).font(.topsetCallout)
                    }
                }
                .onSky(light)
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .combine)
                cup
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s8)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { foot }
        .backgroundPreferenceValue(CupBounds.self) { cup in
            GeometryReader { proxy in
                Landscape(light: light, stage: stage(cup.map { proxy.settled($0) }))
            }
            .overlay { FallingPlates().id(replays) }
            .clearStatusBar(on: light)
            .ignoresSafeArea()
        }
    }

    private var cup: some View {
        let height: CGFloat = typeSize.isAccessibilitySize ? 160 : won.winners.isEmpty ? 275 : 240
        return SetDown {
            WinnersCup(won.mark, winners: won.winners.map(\.id), height: height) { id, size in
                if let side = won.winners.first(where: { $0.id == id }) { RaceFace(side: side, size: size) }
            }
        }
        .id(replays)
        .overlay(alignment: .bottom) {
            // The cup alone, without whoever is over its rim.
            Color.clear.frame(height: height).anchorPreference(key: CupBounds.self, value: .bounds) { $0 }
        }
        .contentShape(.rect)
        .onTapGesture { replays += 1 }
        .cue(.lightTap, trigger: replays)
        .accessibilityHidden(true)
    }

    /// The plate straight behind the cup, however long the words over it are.
    private func stage(_ cup: CGRect?) -> Landscape.Stage {
        guard let cup else { return .init(foot: 260, sun: .init(x: 0.5, y: 0.6), radius: 0.4) }
        return .init(foot: 260, behind: CGPoint(x: cup.midX, y: cup.midY), radius: cup.height * 0.6)
    }

    /// "Your 7th trophy" over "1 trophy ahead of Maya", or "Zia has won 2 against you".
    private var standing: (title: String, line: String?)? {
        guard won.isMine else { return won.tally.map { ($0, nil) } }
        guard let me = leaders?.me, let gap = leaders.flatMap({ LeaderGap($0.trophies) }) else { return nil }
        return (LeaderText.newest(me.won), LeaderText.trophies(gap))
    }

    private var foot: some View {
        VStack(spacing: Space.s4) {
            if let standing {
                VStack(spacing: 2) {
                    Text(verbatim: standing.title).font(.topsetTitle2)
                    if let line = standing.line { Text(verbatim: line).font(.topsetBody) }
                }
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .combine)
            }
            buttons()
        }
        .foregroundStyle(.white)
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
        .frame(maxWidth: .infinity)
    }
}

/// The way from a trophy to everyone's.
struct SeeLeaderboard: View {
    var body: some View {
        NavigationLink("See the leaderboard", value: LeaderboardRoute())
            .font(.topsetHeadline)
            .buttonStyle(.plain)
            .frame(minHeight: HitTarget.min)
    }
}

/// Where the cup is on the page, for the plate behind it.
private nonisolated struct CupBounds: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}
