import Contracts
import Foundation
import SwiftData
import Training

/// The lifter on this phone: who they are and how the app should behave for
/// them. One row; it exists once onboarding's two required answers are in.
@Model
public final class Athlete {
    public enum SignIn: String, Codable, Sendable {
        case apple
        case email
    }

    /// "ath_" and a ULID, made on the phone.
    @Attribute(.unique) public var id: String
    /// From Sign in with Apple, or typed. May be empty; AIs then say "you".
    public var displayName: String
    public var email: String?
    /// Sign in with Apple's stable user identifier, kept to restore the account.
    public var appleUserID: String?
    var signInRaw: String
    var goalRaw: String
    var experienceRaw: String
    public var createdAt: Date
    /// The days they plan to train, as the schema spells them: "mon".
    var trainingDaysRaw: [String] = []
    /// Planned minutes per workout; nil until they say.
    public var sessionMinutes: Int?
    /// Their own words for the goal: "Bench 275 by summer".
    public var goalNote: String?
    /// Optional; helps readiness baselines.
    public var birthYear: Int?
    /// Injuries and limits, as JSON. Every AI reads these before suggesting an exercise.
    var limitsData: Data?
    /// The onboarding step to reopen on; nil once setup is finished.
    var setupStepRaw: String?
    /// How the app behaves for them. Made with the athlete.
    @Relationship(deleteRule: .cascade, inverse: \Preferences.athlete)
    public var preferences: Preferences?
    /// Where they train. One is the default; suggested weights snap to it.
    @Relationship(deleteRule: .cascade, inverse: \Gym.athlete)
    public var gyms: [Gym] = []

    public init(
        displayName: String,
        email: String?,
        appleUserID: String?,
        signIn: SignIn,
        goal: Goal,
        experience: Experience
    ) {
        id = AthleteID().rawValue
        self.displayName = displayName
        self.email = email
        self.appleUserID = appleUserID
        signInRaw = signIn.rawValue
        goalRaw = goal.rawValue
        experienceRaw = experience.rawValue
        createdAt = .now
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
