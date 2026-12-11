import Foundation
import Training

/// The two required answers and the optional name. Nothing is preselected:
/// the lifter picks both before Continue enables.
struct AboutYouForm: Equatable {
    var name: String
    var goal: Goal?
    var experience: Experience?

    init(name: String = "") {
        self.name = name
    }

    var canContinue: Bool { goal != nil && experience != nil }

    /// The name as saved: trimmed, at most 40 characters.
    var savedName: String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
    }
}
