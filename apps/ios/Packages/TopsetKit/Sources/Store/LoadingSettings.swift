import Training

/// The lifter's settings the progression math runs with: their rule for
/// workouts outside a program, their default gym and their weight steps.
struct LoadingSettings {
    var rule: ProgressionRule
    var gym: GymInput
    var steps: LoadSteps
    /// Recent workouts with a near-failure set, read once for every lift.
    var nearFailure: Int
    /// The lifter's experience, which puts a new lifter's barbell compounds on linear progression.
    var experience: String?
    /// The lifter's rating offset before this workout, read once for every lift.
    var offset: RatingOffset?

    init(athlete: Athlete?, nearFailure: Int, offset: RatingOffset? = nil) {
        rule = athlete?.preferences?.progressionRule ?? .double()
        gym = athlete?.defaultGym?.input ?? .standard
        steps = athlete?.preferences?.steps ?? .standard
        self.nearFailure = nearFailure
        experience = athlete?.experience.rawValue
        self.offset = offset
    }

    /// The input with its lift's own pace, read against the lifter's experience (intermediate when unset).
    func paced(_ input: NextTargetInput, mechanic: Mechanic?) -> NextTargetInput {
        var paced = input
        let level = experience.flatMap(Experience.init(rawValue:)) ?? .intermediate
        paced.pacePctPerWeek = input.historyPace(experience: level, mechanic: mechanic ?? .compound)
        return paced
    }

    /// Whether this lifter's lift progresses linearly.
    func linear(_ loadingType: LoadingType, compound: Bool) -> Bool {
        linearFor(experience: experience, loadingType: loadingType, compound: compound)
    }
}
