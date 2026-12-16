import Contracts
import SwiftData

extension Profile {
    /// How the lifter signed in: the email they typed, or their Apple account.
    public struct Account: Hashable, Sendable {
        public var email: String?
        public var appleUserID: String?
        /// The server's id for the account, so the record matches it.
        public var athleteID: AthleteID?

        public init(email: String?, appleUserID: String?, athleteID: AthleteID? = nil) {
            self.email = email
            self.appleUserID = appleUserID
            self.athleteID = athleteID
        }

        /// No account yet: training stays on this iPhone.
        public static let none = Account(email: nil, appleUserID: nil)

        /// Apple when there is an Apple id, email when there is an address, else this iPhone only.
        public var signIn: Athlete.SignIn {
            if appleUserID != nil { return .apple }
            return email == nil && athleteID == nil ? .device : .email
        }
    }

    /// A lifter who started without an account signed in: the athlete takes the
    /// account's id and sign-in and keeps everything logged. Sync sends it all
    /// under the account, so nothing on this iPhone is lost. Only the profile is
    /// queued under the athlete's id, so the old one's entry is dropped and a
    /// new one queued.
    public func signedIn(_ athlete: Athlete, account: Account) {
        guard !athlete.hasAccount else { return }
        if let id = account.athleteID, id.rawValue != athlete.id {
            Outbox.cancel(.putProfile, recordID: athlete.id, in: context)
            athlete.id = id.rawValue
        }
        athlete.email = account.email
        athlete.appleUserID = account.appleUserID
        athlete.signInRaw = account.signIn == .device ? Athlete.SignIn.email.rawValue : account.signIn.rawValue
        save()
        Diagnostics.note("signed in after starting without an account", area: "auth")
    }

    /// The profile, settings and gyms made on this phone before sign-in, and
    /// their unsent changes, so an account's own replace them and nothing here
    /// is sent over them.
    func forgetPhoneProfile(of athlete: Athlete) {
        Outbox.cancel(.putProfile, recordID: athlete.id, in: context)
        if let preferences = athlete.preferences {
            Outbox.cancel(.putSettings, recordID: preferences.id, in: context)
            athlete.preferences = nil
            context.delete(preferences)
        }
        for gym in athlete.gyms {
            Outbox.cancel(.putGym, recordID: gym.id, in: context)
            context.delete(gym)
        }
        athlete.gyms = []
    }
}
