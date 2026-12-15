import Store
import Training

extension WorkoutExercise {
    /// Today's best set of this lift and its id, when it beats every earlier
    /// session by the rules in `LiveBest`.
    func liveBest(previousBestLb: Double?, isCalibrating: Bool) -> (best: LiveBest, setID: String)? {
        let logged = orderedSets.filter(\.isLogged)
        let traits =
            Catalog.exercise(exerciseID)?.traits
            ?? ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        guard
            let best = LiveBest.find(
                sets: logged.map(\.input), traits: traits, previousBestLb: previousBestLb, isCalibrating: isCalibrating)
        else { return nil }
        return (best, logged[best.setIndex].id)
    }
}
