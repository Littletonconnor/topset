import Contracts
import DesignSystem
import SwiftUI

/// One of a friend's workouts: its name, the day, and its first lifts. It opens the workout, unless
/// all there is to see is on the row: a run, a walk, or the workout of someone who hides their lifts.
struct FriendWorkoutRow: View {
    let workout: FriendWorkoutRecord

    /// Lifts drawn on the row.
    private static let drawn = 3

    @Environment(\.dynamicTypeSize) private var typeSize

    static func opens(_ workout: FriendWorkoutRecord) -> Bool { workout.metres == nil && !workout.lifts.isEmpty }

    var body: some View {
        if Self.opens(workout) {
            NavigationLink(value: FriendWorkoutRoute(workout: workout)) { row(opens: true) }
                .buttonStyle(.plain)
        } else {
            row(opens: false)
        }
    }

    private var hasBest: Bool { workout.lifts.contains(where: \.newBest) }

    private func row(opens: Bool) -> some View {
        HStack(spacing: Space.s2) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s1) {
                    Text(verbatim: FriendNews.title(workout)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if hasBest { NewBestMark(.star) }
                }
                Text(verbatim: FriendsText.when(workout.localDate, starting: true))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            .maxLines(1)
            Spacer(minLength: Space.s2)
            if opens {
                if !typeSize.isAccessibilitySize {
                    ForEach(workout.lifts.prefix(Self.drawn), id: \.exerciseID) {
                        ExerciseIcon($0.exerciseID, size: 40)
                    }
                }
                Chevron()
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 64)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text(verbatim: "\(FriendNews.title(workout)), \(FriendsText.when(workout.localDate))")
        )
        .accessibilityValue(hasBest ? Text("New best") : Text(verbatim: ""))
    }
}
