/// Why Supabase Auth refused, sorted by what the screen or sync should do.
public enum AuthError: Error, Equatable, Sendable {
    /// The code is wrong or out of date. Supabase gives one answer for both.
    case wrongCode
    /// Asked for another email too soon after the last.
    case tooSoon
    /// Supabase wants proof that a person is asking before it emails a code.
    case needsCheck
    /// The passkey is still on the phone but not on any account: it was removed, or the account was deleted.
    case unknownPasskey
    /// No network, a timeout, or a server error. Worth trying again.
    case offline
    /// The session ended: the refresh token was used, revoked or deleted.
    /// The lifter has to sign in again.
    case signedOut
    /// Anything else Supabase refused.
    case failed

    /// Sorts an HTTP answer by its status and Supabase's `error_code`.
    init(status: Int, code: String?) {
        switch (status, code) {
        case (_, "otp_expired"), (_, "otp_disabled"): self = .wrongCode
        case (_, "captcha_failed"): self = .needsCheck
        case (_, "webauthn_credential_not_found"): self = .unknownPasskey
        case (429, _): self = .tooSoon
        case (_, "refresh_token_not_found"), (_, "refresh_token_already_used"), (_, "session_not_found"),
            (_, "session_expired"), (_, "user_not_found"), (_, "user_banned"):
            self = .signedOut
        case (408, _), (500...599, _): self = .offline
        default: self = .failed
        }
    }
}
