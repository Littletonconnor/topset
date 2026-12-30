import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// One lift's rack under an open sky with the
/// lifter's level written on it, and one panel below. The largest text sizes
/// swap the picture for the same facts in words.
struct StrengthPage: View {
    let lift: LiftStanding
    let colors: [String: PlateColor]
    let offersFriends: Bool
    let light: TrailLight
    /// The status and navigation bars' height.
    let top: CGFloat
    let onOpen: (StrengthSheet) -> Void
    let onRate: (OwnStrength.Unrated, Double) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var words: CGFloat = 104

    var body: some View {
        if typeSize.isAccessibilitySize {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s5) {
                    header.foregroundStyle(Palette.ink)
                    if !lift.bars.isEmpty { levels }
                    panel
                }
                .padding(.horizontal, Space.s4)
                .padding(.top, top + Space.s2)
                .padding(.bottom, Space.s6)
            }
        } else {
            VStack(spacing: 0) {
                ZStack(alignment: .topLeading) {
                    picture
                    header
                        .onSky(light)
                        .padding(.horizontal, Space.s5)
                        .padding(.top, top + Space.s2)
                        .onGeometryChange(for: CGFloat.self) {
                            $0.size.height
                        } action: {
                            words = $0
                        }
                }
                .clearStatusBar(on: light)
                panel
                    .padding(.horizontal, Space.s3)
                    .padding(.bottom, Space.s2)
            }
        }
    }

    // MARK: The words

    private var header: some View {
        let text = StrengthText.header(lift)
        return VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: lift.name).font(.topsetHeadline).maxLines(1)
            HStack(spacing: Space.s1) {
                Text(verbatim: text.title).font(.topsetLargeTitle)
                if !lift.bars.isEmpty { howLevelsWork }
            }
            if let detail = text.detail { Text(verbatim: detail).font(.topsetCallout) }
        }
        .accessibilityElement(children: .contain)
    }

    private var howLevelsWork: some View {
        Button {
            onOpen(.levels(lift))
        } label: {
            Image(systemName: "info.circle")
                .font(.body)
                .frame(width: HitTarget.min, height: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.vertical, -Space.s3)
        .accessibilityLabel(Text("How levels work"))
    }

    // MARK: The picture

    @ViewBuilder
    private var picture: some View {
        if lift.bars.isEmpty {
            LiftScene(lift.id, light: light, share: 0.55)
        } else {
            StrengthRack(
                bars: lift.bars, mine: lift.level, own: lift.ownMax, people: lift.standers, light: light, top: words,
                spoken: { level in lift.people(on: level).map(StrengthRow.name).formatted() },
                onTap: { onOpen(.people(title: lift.bars[$0].name, rows: lift.people(on: $0))) },
                face: { id, size in
                    let row = lift.rows.first { $0.athleteID == id }
                    FriendFace(
                        id: id, name: row?.displayName ?? "", me: row?.me ?? false, size: size, color: colors[id])
                })
        }
    }

    /// The rack in words, the top level first.
    private var levels: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s4) {
                ForEach(lift.bars.indices.reversed(), id: \.self) { level in
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text(verbatim: lift.bars[level].name)
                            .font(level == lift.level ? .topsetHeadline : .topsetBody)
                            .foregroundStyle(Palette.ink)
                        let people = lift.people(on: level).map(StrengthRow.name)
                        let facts = [
                            lift.bars[level].weight, level == lift.level ? lift.ownMax : nil,
                            people.isEmpty ? nil : people.formatted(),
                        ]
                        Text(verbatim: facts.compactMap { $0 }.joined(separator: " · "))
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private var panel: some View {
        StrengthPanel(
            lift: lift, colors: colors, offersFriends: offersFriends, onOpen: onOpen, onRate: onRate)
    }
}
