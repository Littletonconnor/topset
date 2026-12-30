import Contracts
import Foundation
import SwiftData
import Training

/// The lifter on this phone: who they are and how the app should behave for
/// them. One row; it exists once they have signed in, or started without an account.
/// Sent to PUT /v1/me so their AI reads the same week, goal and limits.
/// Stored fields are generated from `AthleteProfile` in packages/schema/src/athlete.ts.
extension Athlete {
    public enum SignIn: String, Codable, Sendable {
        case apple
        case email
        /// Started without an account: training stays on this iPhone until they sign in.
        case device
    }

    /// A new lifter, under the server's id for their
    /// account, or a new "ath_" ULID made on the phone when there is none.
    /// Signing up asks neither goal nor experience; both hold defaults until they answer.
    public convenience init(
        id: AthleteID = AthleteID(),
        displayName: String,
        email: String?,
        appleUserID: String?,
        signIn: SignIn,
        goal: Goal? = nil,
        experience: Experience? = nil
    ) {
        self.init(id: id.rawValue)
        self.displayName = displayName
        self.email = email
        self.appleUserID = appleUserID
        signInRaw = signIn.rawValue
        basicsAnswered = goal != nil && experience != nil
        if let goal { goalRaw = goal.rawValue }
        if let experience { experienceRaw = experience.rawValue }
    }

    public var signIn: SignIn { SignIn(rawValue: signInRaw) ?? .email }

    /// False until a lifter who started without an account signs in.
    public var hasAccount: Bool { signIn != .device }

    public var goal: Goal {
        get { Goal(rawValue: goalRaw) ?? .general }
        set { goalRaw = newValue.rawValue }
    }

    /// "female", "male" or "other"; nil until the lifter says. Calibration and lift levels read it.
    public var sex: String? {
        get { sexRaw }
        set { sexRaw = newValue }
    }

    /// How they rate a set, by the reps left in a first year and by RPE after; nil when they chose never to be asked.
    public var effort: EffortScale? {
        preferences?.rpePrompt == .never ? nil : EffortScale(experience)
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
        get {
            limitsData.flatMap { data in
                Diagnostics.attempt { try JSONDecoder().decode([TrainingLimit].self, from: data) }
            } ?? []
        }
        set { limitsData = newValue.isEmpty ? nil : Diagnostics.attempt { try JSONEncoder().encode(newValue) } }
    }

    /// Notes pinned to exercises, by exercise id: "Seat 4, pin 6" shows under
    /// that lift's name every time it comes up, in any workout.
    public var exerciseNotes: [String: String] {
        get {
            exerciseNotesData.flatMap { data in
                Diagnostics.attempt { try JSONDecoder().decode([String: String].self, from: data) }
            } ?? [:]
        }
        set { exerciseNotesData = newValue.isEmpty ? nil : Diagnostics.attempt { try JSONEncoder().encode(newValue) } }
    }

    /// The note pinned to one exercise, or nil. Setting blank text unpins it.
    public func pinnedNote(for exerciseID: String) -> String? { exerciseNotes[exerciseID] }

    public func pin(_ note: String?, to exerciseID: String) {
        let text = note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        exerciseNotes[exerciseID] = text.isEmpty ? nil : String(text.prefix(280))
    }

    /// The gym suggested weights snap to: the default, else the first.
    public var defaultGym: Gym? {
        gyms.first(where: \.isDefault) ?? gyms.min { $0.createdAt < $1.createdAt }
    }
}
