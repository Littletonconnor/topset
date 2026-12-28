import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The running challenges a finished workout moved, on Workout complete: the
/// sets just done pull the lifter's rope or let them throw the ball. Read from the phone's copy with no network call. It takes no space
/// for a lifter with no challenge that counts workouts.
public struct CountsForCard: View {
    @Query private var states: [FriendsState]
    private let today: String
    private let sync: SyncService

    /// - Parameters:
    ///   - localDate: the finished workout's day, "2026-12-18".
    ///   - sync: throws a ball the workout has earned.
    public init(localDate: String, sync: SyncService) {
        today = localDate
        self.sync = sync
    }

    public var body: some View {
        if let state = states.first {
            let challenges = state.challenges
            let pulls = challenges.running.contains {
                $0.kind == .week && $0.startsOn <= today && today <= $0.endsOn
            }
            let canThrow = challenges.running.contains { $0.ball?.canThrow == true && $0.endsOn >= today }
            if pulls || canThrow {
                VStack(alignment: .leading, spacing: Space.s4) {
                    if canThrow { BallAfterWorkout(state: state, sync: sync) }
                    if pulls { TugAfterWorkout(state: state, today: today) }
                }
            }
        }
    }
}
