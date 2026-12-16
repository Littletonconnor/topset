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
                Text(
                    reason == .connectAI
                        ? "Your AI reaches your training through your account." : "Back up your training."
                )
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
                Text("Everything on this iPhone comes with you. Sign in on another iPhone and it's all there.")
                    .font(.topsetBody)
                    .foregroundStyle(Palette.ink2)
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
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .email:
                    EmailSignInScreen(signIn: signIn) { path.append(.code(email: $0)) }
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
