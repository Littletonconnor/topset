import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// A workout from start to summary: the live screen, then the summary once it
/// is finished. `AppFeature` presents it full screen and closes it on
/// `onClose`, which also fires after Minimize so the workout keeps running
/// behind Home.
public struct WorkoutFlow: View {
    private let workout: Workout
    private let athlete: Athlete?
    private let links: WorkoutLinks
    private let permissions: SystemPermissions
    private let onClose: () -> Void
    @State private var result: WorkoutResult?
    /// The week the finished workout filled, read once the summary is on screen, so the Finish tap only
    /// swaps screens.
    @State private var week: FinishWeek?
    @Environment(\.modelContext) private var context

    /// - Parameters:
    ///   - links: how Ask your AI, a lift's plan from now on and your AI's
    ///     change to today are drawn; `AppFeature` passes them in.
    ///   - permissions: the system prompts, for the weekly summary offer.
    ///   - finished: opens straight on Workout complete, as the guide does.
    public init(
        workout: Workout, athlete: Athlete?, links: WorkoutLinks = .none, permissions: SystemPermissions = .none,
        finished: WorkoutResult? = nil, onClose: @escaping () -> Void
    ) {
        self.workout = workout
        self.athlete = athlete
        self.links = links
        self.permissions = permissions
        self.onClose = onClose
        _result = State(initialValue: finished)
    }

    public var body: some View {
        content.gymSized().environment(\.effortScale, EffortScale(athlete))
    }

    private var content: some View {
        NavigationStack {
            if let result, let maxDay = MaxDayRun.holds(workout.id), maxDay.isDone {
                MaxDayResultScreen(run: maxDay, workout: workout, result: result, links: links, onDone: onClose)
            } else if let result {
                WorkoutSummaryScreen(
                    result: result, workout: workout, week: week, effort: EffortScale(athlete),
                    permissions: permissions, links: links, onDone: onClose
                )
                .task { week = FinishWeek.read(context) }
            } else {
                LiveWorkoutScreen(
                    workout: workout,
                    athlete: athlete,
                    onMinimize: onClose,
                    onFinished: { finished in
                        Motion.animate(.layout) { result = finished }
                    },
                    onDiscarded: onClose,
                    links: links
                )
            }
        }
    }
}
