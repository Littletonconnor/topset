import Training

extension Workout {
    /// Whether it holds a lift: a run, ride or class logged on its own doesn't.
    public var hasLift: Bool { exercises.contains { !CardioExercises.isCardio($0.exerciseID) } }
}
