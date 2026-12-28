import DesignSystem
import SwiftUI

/// Kinds of challenge under a title, two to a row, or in the largest text one across.
struct RaceTiles: View {
    let group: RaceGroup
    let kinds: [Race.Kind]
    let sides: [Race.Side]
    /// What each says under its name.
    let line: (Race.Kind) -> String
    let onOpen: (Race.Kind) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        TitledSection(group.title) {
            if typeSize.isAccessibilitySize {
                VStack(spacing: Space.s3) { ForEach(kinds, id: \.self) { tile($0) } }
            } else {
                VStack(spacing: Space.s3) {
                    ForEach(rows, id: \.self) { row in
                        HStack(alignment: .top, spacing: Space.s3) {
                            ForEach(row, id: \.self) { tile($0) }
                            // One alone keeps to its half.
                            if row.count == 1 { Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                        }
                        // Both are as tall as the taller.
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(.horizontal, Space.s4)
    }

    private var rows: [[Race.Kind]] {
        stride(from: 0, to: kinds.count, by: 2).map { Array(kinds[$0..<min($0 + 2, kinds.count)]) }
    }

    private func tile(_ kind: Race.Kind) -> some View {
        RaceTile(kind: kind, line: line(kind), sides: sides) { onOpen(kind) }.frame(maxWidth: .infinity)
    }
}

/// What a challenge is, in one picture with its name and a line in the
/// sky. It opens how it goes.
struct RaceTile: View {
    let kind: Race.Kind
    let line: String
    let sides: [Race.Side]
    let action: () -> Void

    private static let picture: CGFloat = 76

    var body: some View {
        let light = TrailLight(at: .now)
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: RaceText.name(kind)).font(.topsetCallout.weight(.semibold))
                Text(verbatim: line).font(.topsetFootnote)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .onSky(light)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding([.leading, .top], Space.s3)
            .padding(.trailing, Space.s1)
            // The taller words in a row set the height of both.
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.bottom, Self.picture)
            .background {
                RacePicture(
                    kind: kind, sides: sides, ready: kind == .workouts || kind == .distance || kind == .firstMiles,
                    // The rack and the pins over the ball would reach the words.
                    place: .underWords(height: kind == .lift || kind == .ball ? Self.picture - Space.s2 : Self.picture),
                    light: light,
                    faceSize: 22)
            }
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .practiceRing(kind == .pushUps ? .race : nil, in: .rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(RaceText.name(kind)). \(line)"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, action)
    }
}
