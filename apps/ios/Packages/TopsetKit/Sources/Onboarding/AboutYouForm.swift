import Foundation
import Store
import Training

/// What About you asks: the goal and the experience, with the optional name.
/// Nothing is preselected until the lifter has answered: they pick both before Save enables.
struct AboutYouForm: Equatable {
    var name: String
    var goal: Goal?
    var experience: Experience?

    @MainActor
    init(_ athlete: Athlete) {
        name = athlete.displayName
        goal = athlete.basicsAnswered ? athlete.goal : nil
        experience = athlete.basicsAnswered ? athlete.experience : nil
    }

    var canSave: Bool { goal != nil && experience != nil }

    /// The name as saved: trimmed, at most 40 characters.
    var savedName: String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
    }

    /// Writes the answers to the lifter's profile, once there are both.
    @MainActor
    func save(to athlete: Athlete, in profile: Profile) {
        guard let goal, let experience else { return }
        athlete.displayName = savedName
        profile.answer(goal: goal, experience: experience, for: athlete)
    }
}
