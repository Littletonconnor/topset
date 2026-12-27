import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend's lift, laid out as the lifter's own page is: the dots in the sky,
/// last time, their level, how to do it and every workout, all of it the friend's.
/// In words for how it moved while their weights are yet to show.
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
    /// Every workout as a row, worked out once on load.
    @State private var rows: [SessionRows.Row] = []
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
        LiftSkyPage(
            exerciseID: exerciseID, title: title, lift: lift?.theirs, isEmpty: isMissing,
            period: $period,
            // A friend's workouts go back 6 months.
            periods: lift == nil ? [] : [.threeMonths, .sixMonths], selected: $selected
        ) {
            if let lift {
                if let history = lift.history {
                    NextTimeCard(next: nil, last: LastTime(history, exerciseID: exerciseID))
                } else if let last = lift.days.first {
                    FriendLastTime(date: last.date)
                }
                links(lift)
                if lift.history == nil {
                    Text(verbatim: weightsNote)
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .padding(.horizontal, Space.s4)
                }
            } else if isMissing {
                FriendLiftMissing(
                    name: friend.firstName, lift: Catalog.name(exerciseID), outcome: outcome, onRetry: onRetry)
            }
        }
        .navigationDestination(isPresented: $showsWorkouts) {
            SessionsScreen(
                exerciseID: exerciseID, name: title, rows: rows,
                note: lift?.history == nil ? weightsNote : nil)
        }
        .task(id: Asked(friendID: friend.athleteID, period: period, readAt: stored.first?.updatedAt)) { await load() }
    }

    /// Why there are no weights yet: their owner is told before they show.
    private var weightsNote: String {
        String(localized: "Weights show once \(friend.firstName) opens the latest Topset.")
    }

    private func links(_ lift: FriendLift) -> some View {
        VStack(spacing: 0) {
            if let level = lift.level { FriendLevelRow(exerciseID: exerciseID, level: level) }
            GuideRow(exerciseID: exerciseID, isLast: false)
            LinkRow(title: SessionNoun.workout.all(rows.count)) { showsWorkouts = true }
        }
        .cardSurface()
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
        rows =
            fresh.history.map { SessionRows.rows($0, exerciseID: exerciseID) } ?? SessionRows.rows(fresh.days)
        lift = fresh
    }
}
