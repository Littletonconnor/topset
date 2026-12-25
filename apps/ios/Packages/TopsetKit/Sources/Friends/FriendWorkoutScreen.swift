import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One of a friend's workouts: every lift they did, with its top set while they share weights.
struct FriendWorkoutScreen: View {
    let workout: FriendWorkoutRecord

    @Query private var states: [FriendsState]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                header
                VStack(spacing: 0) {
                    ForEach(workout.lifts, id: \.exerciseID) { lift in
                        if lift.exerciseID != workout.lifts.first?.exerciseID { Divider().padding(.leading, 76) }
                        row(lift)
                    }
                }
                .cardSurface()
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .titleOnScroll(workout.name)
    }

    private var header: some View {
        HStack(spacing: Space.s3) {
            FriendFace(
                id: workout.athleteID, name: workout.displayName, size: 52,
                color: FriendsWeek.colors(states.first?.tab.people ?? [])[workout.athleteID])
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: workout.name).font(.topsetTitle1).foregroundStyle(Palette.ink)
                Text(verbatim: FriendsText.details(workout)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func row(_ lift: FriendLiftRecord) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 48)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if let top = lift.topSet {
                        Text(verbatim: FriendsText.topSet(top))
                            .font(.topsetBody)
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                    }
                }
            } trailing: {
                if lift.newBest { NewBestMark() }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 68)
        .accessibilityElement(children: .combine)
    }
}
