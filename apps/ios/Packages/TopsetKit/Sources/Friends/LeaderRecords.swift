import Contracts
import DesignSystem
import Store
import SwiftUI

/// Who holds each record: the lift, its figure and their face, two across. A tile opens everyone ranked.
struct LeaderRecords: View {
    let records: [RecordBoard]
    let light: TrailLight

    var body: some View {
        section("Strength", records.filter { !$0.isCardio })
        section("Cardio", records.filter(\.isCardio))
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, _ boards: [RecordBoard]) -> some View {
        if !boards.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel(title)
                RecordTiles(boards: boards, light: light)
            }
        }
    }
}

/// The tiles, two across, or one in the largest text.
private struct RecordTiles: View {
    let boards: [RecordBoard]
    let light: TrailLight

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let column = GridItem(.flexible(), spacing: Space.s3)
        LazyVGrid(
            columns: typeSize.isAccessibilitySize ? [column] : [column, column], spacing: Space.s3
        ) {
            ForEach(boards) { board in
                NavigationLink(value: RecordRoute(recordID: board.id)) { RecordTile(board: board, light: light) }
                    .buttonStyle(.plain)
            }
        }
    }
}

private struct RecordTile: View {
    let board: RecordBoard
    let light: TrailLight

    /// From the tile's bottom to the middle of the bar on it.
    private static let bar: CGFloat = 84

    var body: some View {
        let figure = RecordText.figure(board.holder.entry.value, board.kind)
        let words = RecordText.tile(board)
        VStack(alignment: .leading, spacing: 0) {
            // One line, so the figures of two tiles side by side line up.
            Text(verbatim: words.name).font(.topsetFootnote.weight(.semibold)).maxLines(1)
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: figure).font(.topsetTitle3).monospacedDigit().layoutPriority(1)
                if let note = words.note { Text(verbatim: note).font(.topsetFootnote) }
            }
            .maxLines(1)
            .minimumScaleFactor(0.7)
            Spacer(minLength: 78)
            HStack(spacing: Space.s2) {
                LeaderFace(person: board.holder.person, size: 34).overlay { Circle().stroke(.white, lineWidth: 2) }
                Text(verbatim: board.holder.person.name).font(.topsetHeadline).foregroundStyle(.white).maxLines(1)
            }
        }
        .foregroundStyle(light.ink)
        .padding(Space.s3)
        .frame(maxWidth: .infinity, minHeight: 176, alignment: .topLeading)
        .background { picture }
        .clipShape(.rect(cornerRadius: Radius.xl))
        .contentShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: RecordText.title(board)))
        .accessibilityValue(Text(verbatim: "\(board.holder.person.name), \(figure)"))
    }

    /// The most added to a lift is what went on the bar; every other record is the lifter doing it.
    @ViewBuilder
    private var picture: some View {
        if board.kind == .mostAdded {
            Landscape(light: light, stage: .init(foot: 40, up: Self.bar, radius: 54))
                .overlay(alignment: .bottom) {
                    FrontBar(plates: RecordRow.plates(board.holder.entry.value, onTop: true)).frame(height: 54)
                        .padding(.horizontal, Space.s2)
                        .padding(.bottom, Self.bar - 27)
                }
        } else {
            LiftScene(board.picture, light: light, across: 0.7, share: 0.56)
        }
    }
}
