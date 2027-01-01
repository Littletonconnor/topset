import DesignSystem
import Store
import SwiftUI

/// One line for each way signing in can fail. Kept short and calm: the person
/// is standing in a gym, not debugging.
extension SignInError {
    var title: LocalizedStringKey {
        switch self {
        case .wrongCode: "That code didn't match."
        case .expiredCode: "That code has expired."
        case .tooSoon: "A code is on its way."
        case .needsCheck: "The sign-in check didn't finish."
        case .offline: "No connection"
        case .otherAccount: "That's a different account."
        case .unknownPasskey: "That passkey was removed."
        case .failed: "Sign-in didn't finish."
        }
    }

    var detail: LocalizedStringKey {
        switch self {
        case .wrongCode: "Check the newest email, or send a new code."
        case .expiredCode: "Codes last 10 minutes. Send a new one."
        case .tooSoon: "You can ask for another in a minute."
        case .needsCheck: "Send the code again, or sign in with Apple."
        case .offline: "Signing in needs the internet once. After that, Topset works offline."
        case .otherAccount(.apple, _): "The training on this iPhone is yours through Sign in with Apple. Use that."
        case .otherAccount(_, .some(let email)): "The training on this iPhone belongs to \(email). Use that email."
        case .otherAccount: "The training on this iPhone belongs to the email you first signed in with. Use that."
        case .unknownPasskey: "Use your email, then add a new one in You › Account."
        case .failed: "Try again, or use the other way in."
        }
    }

    var symbol: String {
        self == .offline ? "wifi.slash" : "exclamationmark.circle"
    }
}

/// A problem shown in place, under the thing it is about.
struct SignInProblem: View {
    let error: SignInError

    var body: some View {
        Notice(
            error == .offline ? .attention : .problem, systemImage: error.symbol, title: Text(error.title),
            detail: Text(error.detail))
    }
}
