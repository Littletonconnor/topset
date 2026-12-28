import Contracts
import DesignSystem
import SwiftUI

/// What a challenge just won says over the cup.
struct TrophyWon: Equatable {
    let mark: TrophyCup.Mark
    /// "You won Tug of war", or for one won together how it ended.
    let title: String
    /// "against Maya", "with Maya and Jo".
    let who: String
    /// "by 2.3 mi", where one line says it.
    let detail: String?

    /// A month won in a challenge that starts itself.
    init(_ win: AutomaticChallengesRecord.Win) {
        mark = win.kind.trophy.mark
        (title, who, detail) = (AutomaticText.title(win), AutomaticText.detail(win), nil)
    }

    /// Nil for a result that wasn't won.
    init?(_ result: RaceResult) {
        guard result.outcome == .won, let trophy = result.trophy else { return nil }
        mark = trophy.mark
        let names = RaceText.who(result.others)
        title =
            result.kind.isTogether
            ? result.title : String(localized: "You won \(RaceText.name(result.kind, aim: result.game.aim))")
        who = result.kind.isTogether ? String(localized: "with \(names)") : String(localized: "against \(names)")
        detail = result.kind.isGame || result.kind.isFeat ? nil : result.detail
    }
}

/// The lifter's new trophy, over everything: the cup in front of the plate in the sky, with small plates
/// falling round it, which one it is and how far off the lead that leaves them.
struct TrophyWonPage: View {
    let won: TrophyWon
    let leaders: Leaders?
    let light: TrailLight
    let onDone: () -> Void

    @State private var hasFallen = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(spacing: Space.s6) {
                VStack(spacing: Space.s1) {
                    Text(verbatim: won.title).font(.topsetLargeTitle).accessibilityAddTraits(.isHeader)
                    Text(verbatim: won.who).font(.topsetTitle3)
                    if let detail = won.detail { Text(verbatim: detail).font(.topsetCallout) }
                }
                .foregroundStyle(light.ink)
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .combine)
                TrophyCup(won.mark).frame(height: typeSize.isAccessibilitySize ? 160 : 275)
                    .anchorPreference(key: CupBounds.self, value: .bounds) { $0 }
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s8)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { foot }
        .backgroundPreferenceValue(CupBounds.self) { cup in
            GeometryReader { proxy in
                Landscape(light: light, stage: stage(cup.map { proxy[$0] }))
            }
            .overlay { FallingPlates(hasFallen: hasFallen) }
            .clearStatusBar(on: light)
            .ignoresSafeArea()
        }
        .onAppear { hasFallen = true }
    }

    /// The plate straight behind the cup, however long the words over it are.
    private func stage(_ cup: CGRect?) -> Landscape.Stage {
        guard let cup else { return .init(foot: 260, sun: .init(x: 0.5, y: 0.6), radius: 0.4) }
        return .init(foot: 260, behind: CGPoint(x: cup.midX, y: cup.midY), radius: cup.height * 0.6)
    }

    private var foot: some View {
        VStack(spacing: Space.s4) {
            if let me = leaders?.me, let gap = leaders.flatMap({ LeaderGap($0.trophies) }) {
                VStack(spacing: 2) {
                    Text(verbatim: LeaderText.newest(me.won)).font(.topsetTitle2)
                    Text(verbatim: LeaderText.trophies(gap)).font(.topsetBody)
                }
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .combine)
            }
            PrimaryButton("Done", action: onDone)
            if leaders != nil {
                NavigationLink("See the leaderboard", value: LeaderboardRoute())
                    .font(.topsetHeadline)
                    .buttonStyle(.plain)
                    .frame(minHeight: HitTarget.min)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
        .frame(maxWidth: .infinity)
    }
}

/// Where the cup is on the page, for the plate behind it.
private nonisolated struct CupBounds: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}
