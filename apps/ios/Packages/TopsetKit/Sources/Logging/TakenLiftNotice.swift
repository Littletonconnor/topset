import DesignSystem
import Foundation
import Store
import SwiftUI

/// "Leg Press is busy on Mondays. Start with Leg Curl?" over a lift the
/// lifter has swapped away from on this weekday lately, until its first set. One tap
/// puts the next lift before it; logging a set says the lift was free.
struct TakenLiftNotice: View {
    let lift: WorkoutExercise
    let next: WorkoutExercise
    let day: Date
    /// Nothing is logged yet, so the other lift would open the workout.
    let isFirst: Bool
    let onSwitch: () -> Void

    var body: some View {
        Notice(
            .info, systemImage: "person.2", title: Text(verbatim: Self.title(lift.name, day: day)),
            detail: isFirst ? Text("Start with \(next.name)?") : Text("Do \(next.name) first?")
        ) {
            Button("Switch", action: onSwitch).buttonStyle(.pill)
        }
        .motionTransition(.fade)
    }

    /// "Leg Press is busy on Mondays".
    static func title(_ name: String, day: Date) -> String {
        String(localized: "\(name) is busy on \(day.formatted(.dateTime.weekday(.wide)))s")
    }

    /// The lift to do in place of one often taken: the first after it that is
    /// untouched and usually free. Nil once the lift has a set, or when nothing can go before it.
    static func next(after lift: WorkoutExercise, in workout: Workout, oftenTaken: Set<String>) -> WorkoutExercise? {
        guard oftenTaken.contains(lift.exerciseID), !lift.sets.contains(where: \.isLogged) else { return nil }
        let blocks = workout.blocks
        guard let index = blocks.firstIndex(where: { block in block.contains { $0.id == lift.id } }) else { return nil }
        let free = blocks[(index + 1)...].first { block in
            block.allSatisfy { other in
                !oftenTaken.contains(other.exerciseID) && !other.sets.contains(where: \.isLogged)
            }
        }
        return free?.first
    }

    /// Someone else can be on it: anything but the lifter's own body and a band.
    static func canBeTaken(_ lift: WorkoutExercise) -> Bool {
        guard !lift.sets.contains(where: \.isLogged) else { return false }
        let equipment = Catalog.exercise(lift.exerciseID)?.equipment ?? []
        return equipment.contains { $0 != "bodyweight" && $0 != "band" }
    }
}
