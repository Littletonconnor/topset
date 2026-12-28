import Contracts
import Foundation

extension Athlete {
    /// Signing up asks no name, and the server knows a lifter without one as "Lifter", which can come back
    /// down to a new phone.
    public var isUnnamed: Bool {
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty || name == AthleteProfileRecord.placeholderName
    }
}

extension Profile {
    /// Saves the name friends see. A blank one changes nothing.
    public func setName(_ name: String, for athlete: Athlete) {
        let kept = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        guard !kept.isEmpty else { return }
        athlete.displayName = kept
        save()
        Diagnostics.note("name given", area: "friends")
    }
}
