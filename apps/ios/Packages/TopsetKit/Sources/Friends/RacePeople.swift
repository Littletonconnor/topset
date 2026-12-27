import DesignSystem
import Store
import SwiftUI

/// What everyone has done: two side by side, both ends of a rope, or several from
/// first place down with whoever hasn't answered yet under them.
struct RaceStandings: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    var waiting: [Race.Side] = []
    /// In a card over a picture, so a long list scrolls inside it.
    var inPanel = false
    /// Several friends pull on two sides, which are what is compared.
    var hasTeams = false

    var body: some View {
        if kind == .match {
            LetterRows(sides: sides)
        } else if kind.isGame {
            RacePeople(rows: Self.rows(sides, waiting: waiting, kind: kind), inPanel: inPanel)
        } else if hasTeams {
            VStack(alignment: .leading, spacing: Space.s3) {
                RaceEndRow(end: RaceRope(sides).mine)
                RaceEndRow(end: RaceRope(sides).theirs)
                if !waiting.isEmpty {
                    RacePeople(rows: Self.rows([], waiting: waiting, kind: kind), inPanel: inPanel)
                }
            }
        } else if sides.count + waiting.count > 2 {
            RacePeople(rows: Self.rows(sides, waiting: waiting, kind: kind), inPanel: inPanel)
        } else {
            RaceFigures(kind: kind, sides: sides)
        }
    }

    static func rows(_ sides: [Race.Side], waiting: [Race.Side], kind: Race.Kind) -> [RacePeople.Row] {
        // Nobody is ahead in a game won together, and a ball has only whoever is left with it.
        let isRanked = !kind.isTogether && kind != .ball
        let people =
            isRanked ? Race.placed(sides, kind: kind) : sides.map { Race.Placed(place: 0, side: $0) }
        return people.map { placed in
            RacePeople.Row(
                side: placed.side, place: isRanked ? placed.place : nil,
                detail: RaceText.counted(placed.side, kind: kind))
        }
            + waiting.map { RacePeople.Row(side: $0, detail: String(localized: "Hasn’t answered")) }
    }
}

/// One end of the rope: its faces, who they are and how much of their plans they have done.
private struct RaceEndRow: View {
    let end: RaceRope.End

    var body: some View {
        HStack(spacing: Space.s3) {
            HStack(spacing: -Space.s3) { ForEach(end.sides) { RaceFace(side: $0, size: 32) } }
            SideBySide {
                Text(verbatim: RaceText.who(end)).font(.topsetHeadline).foregroundStyle(Palette.ink)
            } trailing: {
                Text(verbatim: RaceText.done(end))
                    .font(.topsetBody)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The people on the page of a challenge that is on, and how they stand.
struct RacePagePeople: View {
    let race: Race
    var inPanel = false

    var body: some View {
        if race.kind.isGame, race.kind != .match || !race.hasStarted {
            RacePeople(rows: GameText.rows(race), inPanel: inPanel)
        } else {
            RaceStandings(
                kind: race.kind, sides: race.sides, waiting: race.waiting, inPanel: inPanel, hasTeams: race.hasTeams)
        }
    }
}

/// One that still waits: who is in and who hasn't answered, then when it starts.
struct RaceAnswers: View {
    let race: Race
    var inPanel = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            RacePeople(rows: RaceText.answers(race), inPanel: inPanel)
            Text(verbatim: RaceText.start(race, today: LocalDate.string(for: .now)))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Everyone in a challenge, a line each: their place, their face and what they
/// have done or whether they have answered.
struct RacePeople: View {
    struct Row: Identifiable, Equatable {
        let side: Race.Side
        /// Nil before it starts, and for someone who isn't in it yet.
        var place: Int?
        let detail: String
        var id: String { side.id }
    }

    let rows: [Row]
    var inPanel = false

    @ScaledMetric(relativeTo: .body) private var rowHeight: CGFloat = 44
    /// Half a row shows that there are more.
    private static let shown = 4.5

    var body: some View {
        if inPanel, Double(rows.count) > Self.shown {
            ScrollView { list }.frame(height: min(rowHeight * Self.shown, 260)).scrollIndicators(.visible)
        } else {
            list
        }
    }

    private var list: some View {
        let numbered = rows.contains { $0.place != nil }
        return VStack(spacing: 0) {
            ForEach(rows) { row in
                HStack(spacing: Space.s3) {
                    if numbered {
                        Text(verbatim: row.place.map { "\($0)" } ?? "")
                            .font(.topsetHeadline)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                            .frame(minWidth: Space.s4)
                    }
                    RaceFace(side: row.side, size: 32)
                    SideBySide {
                        Text(verbatim: row.side.me ? String(localized: "You") : row.side.firstName)
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                    } trailing: {
                        Text(verbatim: row.detail)
                            .font(.topsetBody)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                    }
                    .maxLines(1)
                }
                .frame(minHeight: rowHeight)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: Self.spoken(row)))
            }
        }
    }

    /// "2nd, You, 31 of 52 sets".
    static func spoken(_ row: Row) -> String {
        [row.place.map(RaceText.ordinal), row.side.me ? String(localized: "You") : row.side.firstName, row.detail]
            .compactMap { $0 }.joined(separator: ", ")
    }
}
