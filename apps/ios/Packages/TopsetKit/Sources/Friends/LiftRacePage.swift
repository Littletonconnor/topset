import DesignSystem
import Foundation
import Store
import SwiftUI

/// One lift, under way: both gains from the same start, and what each has
/// gained. Percent only, so nobody's weights are shown.
struct LiftRacePage: View {
    let race: Race
    /// Whether the lines have left the start.
    let ready: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            LiftRaceChart(sides: race.sides.map { $0.arriving(ready) }, from: race.from, to: race.to)
            Card {
                RaceFigures(kind: .lift, sides: race.sides)
            }
            RaceNote(
                "The gain is in est. max since the start, in percent. A heavier or longer set at the same RPE moves it."
            )
        }
    }
}

/// The two lines on a card, with the days it runs from and to.
struct LiftRaceChart: View {
    let sides: [Race.Side]
    let from: String
    let to: String

    var body: some View {
        GainLines(lines: sides.map(\.line), dates: (Self.day(from), Self.day(to))) { line in
            if let side = sides.first(where: { $0.id == line.id }) { RaceFace(side: side, size: 34) }
        }
        .frame(height: 280)
        .padding(.vertical, Space.s2)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    /// "Dec 7".
    static func day(_ localDate: String) -> String {
        LocalDate.date(from: localDate).map { $0.formatted(.dateTime.month(.abbreviated).day()) } ?? ""
    }
}
