import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One of a friend's workouts: its lifts side by side at the top, then every lift they did, with its top set while they share weights.
struct FriendWorkoutScreen: View {
    let workout: FriendWorkoutRecord

    @Query private var states: [FriendsState]

    @Environment(\.skyTime) private var skyTime

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        SkyPage(title: workout.name, light: light) { place in
            SkyHeader(picture, place: place, light: light) {
                VStack(alignment: .leading, spacing: Space.s2) {
                    HStack(spacing: Space.s2) {
                        FriendFace(
                            id: workout.athleteID, name: workout.displayName, size: 32,
                            color: FriendsWeek.colors(states.first?.tab.people ?? [])[workout.athleteID])
                        Text(verbatim: FriendsText.firstName(workout.displayName)).font(.topsetHeadline)
                    }
                    .accessibilityElement(children: .combine)
                    SkyWords(title: workout.name, detail: FriendsText.details(workout))
                }
            } ground: {
            }
        } rest: {
            VStack(spacing: 0) {
                ForEach(workout.lifts, id: \.exerciseID) { lift in
                    if lift.exerciseID != workout.lifts.first?.exerciseID { Divider().padding(.leading, 76) }
                    row(lift)
                }
            }
            .cardSurface()
        }
    }

    /// The lifts on one floor, a star under each new best. How many sets they did isn't shared.
    private var picture: HeaderPicture {
        workout.lifts.count == 1
            ? .lifter(workout.lifts[0].exerciseID)
            : .lifts(workout.lifts.map { WorkoutFloor.Lift($0.exerciseID, sets: 0, isBest: $0.newBest) })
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
