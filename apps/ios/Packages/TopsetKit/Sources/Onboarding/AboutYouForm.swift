import Foundation
import Store
import Training

/// The two required answers and the optional name. Nothing is preselected for a
/// new lifter: they pick both before Continue enables.
struct AboutYouForm: Equatable {
    var name: String
    var goal: Goal?
    var experience: Experience?

    init(name: String = "") {
        self.name = name
    }

    /// The answers already given, for the welcome again.
    init(_ athlete: Athlete) {
        name = athlete.displayName
        goal = athlete.goal
        experience = athlete.experience
    }

    var canContinue: Bool { goal != nil && experience != nil }

    /// The name as saved: trimmed, at most 40 characters.
    var savedName: String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
    }
}
