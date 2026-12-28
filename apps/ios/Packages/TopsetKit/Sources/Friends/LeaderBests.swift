import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The latest new bests, whoever set them.
struct LeaderBests: View {
    let leaders: Leaders

    /// Shown before See all.
    private static let first = 4

    /// Everyone's new bests as stacks of gold plates.
    struct Sky: View {
        let ranked: [Leaders.Ranked]
        let light: TrailLight

        var body: some View {
            RankHeadline(
                title: LeaderText.bestsTitle, line: LeaderText.bestsLine(LeaderGap(ranked)), light: light)
            BestStacks(shown.map { BestStack(id: $0.id, name: $0.person.name, count: $0.count) }, light: light) {
                id, size in
                LeaderFace(person: ranked.first { $0.id == id }?.person, size: size)
            }
            .frame(height: BestStack.height(most: shown.map(\.count).max() ?? 0))
            .overlay { openers }
        }

        /// As many as stand side by side, the lifter always one of them.
        private var shown: [Leaders.Ranked] {
            let first = ranked.prefix(8)
            guard !first.contains(where: \.person.me), let mine = ranked.first(where: \.person.me) else {
                return Array(first)
            }
            return first.dropLast() + [mine]
        }

        /// A tap on a stack, and what VoiceOver reads for it.
        private var openers: some View {
            GeometryReader { proxy in
                HStack(spacing: 0) {
                    ForEach(shown) { entry in
                        let words = Text(verbatim: "\(entry.place), \(entry.person.name)")
                        let bests = Text(verbatim: LeaderText.bests(entry.count))
                        if entry.person.me {
                            Color.clear.accessibilityElement().accessibilityLabel(words).accessibilityValue(bests)
                        } else {
                            NavigationLink(value: BesideRoute(friendID: entry.id)) {
                                Color.clear.contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(words)
                            .accessibilityValue(bests)
                        }
                    }
                }
                .frame(width: BestStack.width(shown.count, in: proxy.size.width))
                .frame(maxWidth: .infinity)
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                if !leaders.latest.isEmpty { BestColumns() }
                Text("A new best is a lift’s est. max going up.").font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            if !leaders.latest.isEmpty {
                VStack(spacing: 0) {
                    BestRows(bests: Array(leaders.latest.prefix(Self.first)))
                    if leaders.latest.count > Self.first {
                        Divider().padding(.leading, Space.s4)
                        SeeAllRow(title: String(localized: "See all new bests"), route: LatestBestsRoute())
                    }
                }
                .cardSurface()
            }
        }
    }
}

/// Over a card of new bests: what the figures in it are.
private struct BestColumns: View {
    var body: some View {
        HStack {
            SectionLabel("Latest")
            Spacer(minLength: Space.s2)
            SectionLabel("Est. max").padding(.trailing, Space.s4)
        }
    }
}

/// New bests in a card: the lift, whose and when, then what it is now and was before.
struct BestRows: View {
    let bests: [Leaders.Best]

    var body: some View {
        ForEach(bests) { best in
            if best.id != bests.first?.id { Divider().padding(.leading, 72) }
            HStack(spacing: Space.s3) {
                ExerciseIcon(best.record.exerciseID, size: 44)
                SideBySide {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: Catalog.name(best.record.exerciseID)).font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                        HStack(spacing: Space.s1) {
                            LeaderFace(person: best.person, size: 20)
                            Text(verbatim: LeaderText.who(best)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    }
                    .maxLines(2)
                } trailing: {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(verbatim: loadLabel(best.record.e1rmLb, whole: true)).font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                        Text("was \(loadLabel(best.record.wasLb, whole: true))").font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                    }
                    .monospacedDigit()
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .accessibilityElement(children: .combine)
        }
    }
}

/// Every new best on the phone, newest first.
struct LatestBestsScreen: View {
    var body: some View {
        LeadersReader { leaders in
            ScrollView {
                VStack(spacing: Space.s3) {
                    BestColumns()
                    LazyVStack(spacing: 0) { BestRows(bests: leaders.latest) }.cardSurface()
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
            }
        }
        .background(Palette.bg)
        .navigationTitle("New bests")
        .navigationBarTitleDisplayMode(.inline)
    }
}
