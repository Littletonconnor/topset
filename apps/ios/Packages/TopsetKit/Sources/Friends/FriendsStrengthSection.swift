import Contracts
import DesignSystem
import SwiftUI

/// Strength, a tap from Friends: one hill per lift that two or more people
/// log, each person's face on their level, and what they gained in 12 weeks. Levels
/// are fair across sex, age and body weight, so there are no ranks and no
/// weights here. While none of the lifter's own lifts has a level yet, a
/// line under the cards says what it takes.
struct FriendsStrengthSection: View {
    let boards: [StrengthBoardRecord]
    /// The lifter's own sex from their profile; a level needs female or male.
    let sex: String?
    let colors: [String: PlateColor]

    private var hint: String? {
        let mine = boards.compactMap { board in board.rows.first { $0.me } }
        guard !mine.isEmpty, mine.allSatisfy({ $0.level == nil }) else { return nil }
        return FriendsText.levelHint(sex: sex)
    }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: Space.s4) {
            ForEach(boards) { board in
                VStack(alignment: .leading, spacing: 0) {
                    StrengthHill(exerciseID: board.exerciseID, people: Self.people(board.rows, colors: colors))
                        .padding(.bottom, Space.s1)
                    ForEach(Self.shortened(board.rows), id: \.athleteID) { row in
                        StrengthRow(row: row, color: colors[row.athleteID])
                    }
                    if board.rows.count > Self.shown + 1 {
                        SeeAllRow(
                            title: String(localized: "See all \(board.rows.count)"),
                            route: StrengthBoardRoute(exerciseID: board.exerciseID))
                    }
                }
                .padding(.bottom, Space.s2)
                .cardSurface()
                .clipShape(.rect(cornerRadius: Radius.xl))
            }
            if let hint {
                Text(verbatim: hint)
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s4)
            }
        }
    }

    static let shown = 3

    /// Everyone on the lift's hill, the lifter in front.
    static func people(_ rows: [StrengthRowRecord], colors: [String: PlateColor]) -> [StrengthHill.Person] {
        (rows.filter(\.me) + rows.filter { !$0.me }).map { row in
            StrengthHill.Person(
                id: row.athleteID, name: row.displayName, me: row.me, level: row.level, color: colors[row.athleteID])
        }
    }

    /// The lifter's own row and the first three friends', in the server's order.
    static func shortened(_ rows: [StrengthRowRecord]) -> [StrengthRowRecord] {
        let mine = rows.filter(\.me)
        return mine + rows.filter { !$0.me }.prefix(shown)
    }
}

/// One person on a lift: face, name, level and 12-week gain.
struct StrengthRow: View {
    let row: StrengthRowRecord
    let color: PlateColor?

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: row.athleteID, name: row.displayName, me: row.me, size: 32, color: color)
            SideBySide {
                Text(verbatim: row.me ? "You" : FriendsText.firstName(row.displayName))
                    .font(row.me ? .topsetHeadline : .topsetBody)
                    .foregroundStyle(Palette.ink)
                    .maxLines(1)
            } trailing: {
                VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                    Text(verbatim: FriendsText.level(row.level))
                        .font(.topsetCallout.weight(.semibold))
                        .foregroundStyle(row.level == nil ? Palette.ink2 : Palette.ink)
                    if let gain = FriendsText.gain(row.gainPct) {
                        Label(gain, systemImage: "arrow.up")
                            .labelStyle(.titleAndIcon)
                            .font(.topsetFootnote)
                            .monospacedDigit()
                            .foregroundStyle(Palette.statusUp)
                    }
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s1)
        .frame(minHeight: 48)
        .accessibilityElement(children: .combine)
    }
}
