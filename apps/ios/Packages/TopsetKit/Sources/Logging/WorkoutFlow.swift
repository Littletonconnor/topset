import DesignSystem
import Store
import SwiftUI

/// A workout from start to summary: the live screen, then the summary once it
/// is finished. `AppFeature` presents it full screen and closes it on
/// `onClose`, which also fires after Minimize so the workout keeps running
/// behind Home.
public struct WorkoutFlow: View {
    private let workout: Workout
    private let athlete: Athlete?
    private let links: WorkoutLinks
    private let onClose: () -> Void
    @State private var result: WorkoutResult?

    /// - Parameter links: how Ask your AI, a lift's plan from now on and your
    ///   AI's change to today are drawn; `AppFeature` passes them in.
    public init(workout: Workout, athlete: Athlete?, links: WorkoutLinks = .none, onClose: @escaping () -> Void) {
        self.workout = workout
        self.athlete = athlete
        self.links = links
        self.onClose = onClose
    }

    public var body: some View {
        content.gymSized()
    }

    private var content: some View {
        NavigationStack {
            if let result {
                WorkoutSummaryScreen(result: result, workout: workout, onDone: onClose)
            } else {
                LiveWorkoutScreen(
                    workout: workout,
                    athlete: athlete,
                    onMinimize: onClose,
                    onFinished: { finished in Motion.animate(.layout) { result = finished } },
                    onDiscarded: onClose,
                    links: links
                )
            }
        }
    }
}
