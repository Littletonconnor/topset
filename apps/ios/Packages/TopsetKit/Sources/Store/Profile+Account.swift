import Contracts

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
    }
}
