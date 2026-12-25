import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend's lift, laid out as the lifter's own page is: the level, the
/// chart, last time, how to do it and every workout, all of it the friend's.
/// In percent while they keep weights private.
struct FriendLiftPage: View {
    let exerciseID: String
    let friend: FriendRecord
    /// "Justin’s Back Squat".
    let title: String
    /// How asking the server went, for when the phone has nothing to draw.
    let outcome: FriendLiftsRead
    let onRetry: () -> Void

    @Query private var stored: [FriendLiftsState]
    @State private var period: ExerciseScreen.Period = .sixMonths
    @State private var lift: FriendLift?
    /// The phone has none of this friend's workouts on the lift.
    @State private var isMissing = false
    @State private var selected: LiftDots.Dot?
    @State private var showsWorkouts = false

    init(
        exerciseID: String, friend: FriendRecord, title: String, outcome: FriendLiftsRead,
        onRetry: @escaping () -> Void
    ) {
        self.exerciseID = exerciseID
        self.friend = friend
        self.title = title
        self.outcome = outcome
        self.onRetry = onRetry
        _stored = Query(filter: #Predicate<FriendLiftsState> { $0.id == exerciseID })
    }

    /// What the chart is worked out from.
    private struct Asked: Equatable {
        let friendID: String
        let period: ExerciseScreen.Period
        let readAt: Date?
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            FriendLiftHeader(
                exerciseID: exerciseID, title: title, level: lift?.level, isRead: lift != nil || isMissing)
            if let lift {
                LiftDotsCard(
                    // A friend's workouts go back 6 months.
                    period: $period, periods: [.threeMonths, .sixMonths], lift: lift.theirs,
                    selected: $selected)
                if let last = lift.workouts.first { FriendLastTime(last: last) }
                GuideRow(exerciseID: exerciseID)
                AllRow(label: SessionNoun.workout.all(lift.workouts.count)) { showsWorkouts = true }
                    .cardSurface()
            } else if isMissing {
                FriendLiftMissing(
                    name: friend.firstName, lift: Catalog.name(exerciseID), outcome: outcome, onRetry: onRetry)
            }
        }
        .navigationDestination(isPresented: $showsWorkouts) {
            FriendLiftWorkouts(exerciseID: exerciseID, title: title, workouts: lift?.workouts ?? [])
        }
        .task(id: Asked(friendID: friend.athleteID, period: period, readAt: stored.first?.updatedAt)) { await load() }
    }

    private func load() async {
        guard let record = stored.first?.lifts?.friends.first(where: { $0.athleteID == friend.athleteID }) else {
            lift = nil
            isMissing = true
            return
        }
        let fresh = await FriendLift.make(record, since: period.start())
        // Cancelled when the range changes, so a slow one never lands late.
        guard !Task.isCancelled else { return }
        selected = nil
        isMissing = false
        lift = fresh
    }
}
