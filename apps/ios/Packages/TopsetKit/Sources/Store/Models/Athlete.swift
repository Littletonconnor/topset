import Contracts
import Foundation
import SwiftData
import Training

/// The lifter on this phone: who they are and how the app should behave for
/// them. One row; it exists once onboarding's two required answers are in.
/// Sent to PUT /v1/me so their AI reads the same week, goal and limits.
/// Stored fields are generated from `AthleteProfile` in packages/schema/src/athlete.ts.
extension Athlete {
    public enum SignIn: String, Codable, Sendable {
        case apple
        case email
    }

    /// A new lifter at the first setup step, under the server's id for their
    /// account, or a new "ath_" ULID made on the phone when there is none.
    public convenience init(
        id: AthleteID = AthleteID(),
        displayName: String,
        email: String?,
        appleUserID: String?,
        signIn: SignIn,
        goal: Goal,
        experience: Experience
    ) {
        self.init(id: id.rawValue)
        self.displayName = displayName
        self.email = email
        self.appleUserID = appleUserID
        signInRaw = signIn.rawValue
        goalRaw = goal.rawValue
        experienceRaw = experience.rawValue
        setupStepRaw = SetupStep.first.rawValue
    }

    public var signIn: SignIn { SignIn(rawValue: signInRaw) ?? .email }

    public var goal: Goal {
        get { Goal(rawValue: goalRaw) ?? .general }
        set { goalRaw = newValue.rawValue }
    }

    public var experience: Experience {
        get { Experience(rawValue: experienceRaw) ?? .intermediate }
        set { experienceRaw = newValue.rawValue }
    }

    public var trainingDays: [Weekday] {
        get { trainingDaysRaw.compactMap(Weekday.init(rawValue:)).sorted() }
        set { trainingDaysRaw = Set(newValue).sorted().map(\.rawValue) }
    }

    public var limits: [TrainingLimit] {
        get { limitsData.flatMap { try? JSONDecoder().decode([TrainingLimit].self, from: $0) } ?? [] }
        set { limitsData = newValue.isEmpty ? nil : try? JSONEncoder().encode(newValue) }
    }

    /// The onboarding step to reopen on, or nil once setup is finished.
    public var setupStep: SetupStep? {
        get { setupStepRaw.flatMap(SetupStep.init(rawValue:)) }
        set { setupStepRaw = newValue?.rawValue }
    }

    /// The gym suggested weights snap to: the default, else the first.
    public var defaultGym: Gym? {
        gyms.first(where: \.isDefault) ?? gyms.min { $0.createdAt < $1.createdAt }
    }
}
