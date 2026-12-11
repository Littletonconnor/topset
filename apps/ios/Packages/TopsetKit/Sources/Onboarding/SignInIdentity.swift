import Foundation

/// Who signed in, before the profile exists: what Sign in with Apple shared,
/// or the email typed on the fallback screen. Apple shares the name and email
/// only on the first sign-in, so both may be missing.
struct SignInIdentity: Hashable, Sendable {
    var name: String
    var email: String?
    var appleUserID: String?

    /// "Connor Littleton" from Apple's name parts; empty when Apple shared none.
    static func name(from parts: PersonNameComponents?) -> String {
        guard let parts else { return "" }
        return parts.formatted(.name(style: .medium)).trimmingCharacters(in: .whitespaces)
    }

    /// A plausible address: something@something.something, no spaces.
    static func isEmail(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.contains(" "), let at = trimmed.firstIndex(of: "@") else { return false }
        let local = trimmed[..<at]
        let domain = trimmed[trimmed.index(after: at)...]
        return !local.isEmpty && domain.contains(".") && !domain.hasPrefix(".") && !domain.hasSuffix(".")
    }
}
