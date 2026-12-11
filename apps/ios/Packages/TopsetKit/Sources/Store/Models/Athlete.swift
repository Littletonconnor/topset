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

    public enum RPEPrompt: String, Codable, Sendable, CaseIterable {
        case never
        /// After each working set; never on warm-ups. The default.
        case working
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
    var rpePromptRaw: String
    /// Rest after a compound lift's set, then after an isolation lift's.
    public var restCompoundSeconds: Int
    public var restIsolationSeconds: Int
    public var createdAt: Date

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
        rpePromptRaw = RPEPrompt.working.rawValue
        restCompoundSeconds = 150
        restIsolationSeconds = 90
        createdAt = .now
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

    public var rpePrompt: RPEPrompt {
        get { RPEPrompt(rawValue: rpePromptRaw) ?? .working }
        set { rpePromptRaw = newValue.rawValue }
    }
}
