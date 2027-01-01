import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Signing in later, for a lifter who started without an account: from
/// You › Account, or before Connect your AI, which needs an account for the
/// AI to reach. Everything on this iPhone stays and syncs to the account; an
/// account that already has training brings it back alongside.
public struct SignInSheet: View {
    /// Why the sheet opened, for the line under the title.
    public enum Reason: Sendable {
        case account
        case connectAI
        /// The account's session ended on this iPhone: how the lifter signed in before, and their email.
        case again(Athlete.SignIn, email: String?)

        /// Signing in for the first time, or again once there is an account.
        public init(for athlete: Athlete) {
            self = athlete.hasAccount ? .again(athlete.signIn, email: athlete.email) : .account
        }

        var title: LocalizedStringKey {
            switch self {
            case .account: "Back up your training."
            case .connectAI: "Your AI reaches your training through your account."
            case .again: "Your training is safe on this iPhone."
            }
        }

        var detail: LocalizedStringKey {
            switch self {
            case .account, .connectAI:
                "Everything on this iPhone comes with you. Sign in on another iPhone and it's all there."
            case .again(.apple, _): "Sign in with Apple, as before, and what's new goes to your account."
            case .again(_, .some(let email)): "Sign in with \(email), as before, and what's new goes to your account."
            case .again: "Sign in the way you did before, and what's new goes to your account."
            }
        }
    }

    private enum Route: Hashable {
        case email
        case code(email: String)
    }

    private let signIn: any SignInService
    private let reason: Reason
    private let onSignedIn: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var path: [Route] = []

    /// - Parameters:
    ///   - signIn: the account service the app runs on.
    ///   - reason: where the sheet opened from.
    ///   - onSignedIn: called once the account is on this iPhone.
    public init(signIn: any SignInService, reason: Reason, onSignedIn: @escaping () -> Void) {
        self.signIn = signIn
        self.reason = reason
        self.onSignedIn = onSignedIn
    }

    public var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: Space.s5) {
                SceneCard(
                    "clean-and-jerk",
                    title: Text(reason.title), detail: Text(reason.detail))
                Spacer(minLength: Space.s6)
                SignInButtons(
                    signIn: signIn,
                    onSignedIn: { finish($0) },
                    onEmail: { path.append(.email) }
                )
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s2)
            .padding(.bottom, Space.s2)
            .background(Palette.bg)
            .navigationTitle("Sign in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .email:
                    EmailSignInScreen(
                        signIn: signIn, onCodeSent: { path.append(.code(email: $0)) },
                        onPasskey: { finish(SignInIdentity(name: "", email: $0.email)) })
                case .code(let email):
                    CodeScreen(email: email, signIn: signIn) {
                        finish(SignInIdentity(name: "", email: email))
                    }
                }
            }
        }
    }

    /// The athlete keeps its id and everything logged, and takes the account's sign-in.
    private func finish(_ identity: SignInIdentity) {
        let profile = Profile(context: context)
        if let athlete = profile.current() {
            profile.signedIn(
                athlete,
                account: Profile.Account(
                    email: identity.email, appleUserID: identity.appleUserID, athleteID: signIn.athleteID))
        }
        onSignedIn()
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        SignInSheet(signIn: OnDeviceSignIn(), reason: .account) {}
    }
    .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
