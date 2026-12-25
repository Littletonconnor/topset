import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One lift, under way: every gain from the same start, and what each has
/// gained. Percent only, so nobody's weights are shown.
struct LiftRacePage: View {
    let race: Race
    /// Whether the lines have left the start.
    let ready: Bool
    /// The friend's page of the lift; nil when they don't show it.
    let theirs: FriendLiftRoute?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            LiftRaceChart(sides: race.sides.map { $0.arriving(ready) }, from: race.from, to: race.to)
            Card {
                RacePagePeople(race: race)
            }
            if let theirs { theirLift(theirs) }
            RaceNote(
                EffortScale.current == .rpe
                    ? "The gain is in est. max since the start, in percent. A heavier or longer set at the same RPE moves it."
                    : "The gain is in est. max since the start, in percent. A heavier or longer set with the same reps left moves it."
            )
        }
    }

    private func theirLift(_ route: FriendLiftRoute) -> some View {
        NavigationLink(value: route) {
            HStack(spacing: Space.s3) {
                ExerciseIcon(route.exerciseID, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(race.friend.firstName)’s \(Catalog.name(route.exerciseID))").font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                    Text("Last 6 months").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: 0)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s2)
            .frame(minHeight: 64)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
    }
}

/// Everyone's lines on a card, with the days it runs from and to.
struct LiftRaceChart: View {
    let sides: [Race.Side]
    let from: String
    let to: String

    var body: some View {
        GainLines(lines: sides.map(\.line), dates: (ChallengeText.day(from), ChallengeText.day(to))) { line in
            if let side = sides.first(where: { $0.id == line.id }) { RaceFace(side: side, size: 34) }
        }
        .frame(height: 280)
        .padding(.vertical, Space.s2)
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }
}
