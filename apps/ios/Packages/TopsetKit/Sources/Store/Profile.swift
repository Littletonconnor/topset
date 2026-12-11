import Foundation
import SwiftData
import os
import Training

/// The lifter's own record: made once at the end of onboarding's required
/// questions, then edited from Settings.
@MainActor
public struct Profile {
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// The lifter on this phone, once onboarding has made one.
    public func current() -> Athlete? {
        var descriptor = FetchDescriptor<Athlete>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// Makes the lifter's record from sign-in and the two required answers.
    @discardableResult
    public func create(
        name: String,
        email: String?,
        appleUserID: String?,
        goal: Goal,
        experience: Experience
    ) -> Athlete {
        if let existing = current() {
            existing.goal = goal
            existing.experience = experience
            if !name.isEmpty { existing.displayName = name }
            save()
            return existing
        }
        let athlete = Athlete(
            displayName: String(name.trimmingCharacters(in: .whitespaces).prefix(40)),
            email: email,
            appleUserID: appleUserID,
            signIn: appleUserID == nil ? .email : .apple,
            goal: goal,
            experience: experience
        )
        context.insert(athlete)
        save()
        return athlete
    }

    public func save() {
        do {
            try context.save()
        } catch {
            WorkoutLog.log.error("Could not save the profile: \(error.localizedDescription, privacy: .public)")
        }
    }
}
