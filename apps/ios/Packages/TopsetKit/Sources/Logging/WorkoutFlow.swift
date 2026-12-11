import Store
import SwiftUI

/// A workout from start to summary: the live screen, then the summary once it
/// is finished. `AppFeature` presents it full screen and closes it on
/// `onClose`, which also fires after Minimize so the workout keeps running
/// behind Home.
public struct WorkoutFlow: View {
    private let workout: Workout
    private let athlete: Athlete?
    private let onClose: () -> Void
    @State private var result: WorkoutResult?

    public init(workout: Workout, athlete: Athlete?, onClose: @escaping () -> Void) {
        self.workout = workout
        self.athlete = athlete
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            if let result {
                WorkoutSummaryScreen(result: result, workout: workout, onDone: onClose)
            } else {
                LiveWorkoutScreen(
                    workout: workout,
                    athlete: athlete,
                    onMinimize: onClose,
                    onFinished: { finished in withAnimation(.snappy) { result = finished } },
                    onDiscarded: onClose
                )
            }
        }
    }
}
