import Store
import SwiftData
import SwiftUI

/// First run: Welcome, sign-in (Apple, or email and a 6-digit code), then the
/// two required questions. Everything else (Health, notifications, connecting
/// an AI) is optional and lives in Settings until those features ship. Saving the profile ends onboarding;
/// `AppFeature` watches for it.
public struct OnboardingFlow: View {
    enum Step: Hashable {
        case email
        case code(email: String)
        case aboutYou(SignInIdentity)
    }

    private let signIn: any SignInService
    private let onFinished: (Athlete) -> Void
    @Environment(\.modelContext) private var context
    @State private var path: [Step] = []

    /// - Parameter signIn: the account service. `OnDeviceSignIn` until Supabase
    ///   Auth is connected.
    public init(signIn: any SignInService, onFinished: @escaping (Athlete) -> Void) {
        self.signIn = signIn
        self.onFinished = onFinished
    }

    public var body: some View {
        NavigationStack(path: $path) {
            WelcomeScreen(
                signIn: signIn,
                onSignedIn: { path.append(.aboutYou($0)) },
                onEmail: { path.append(.email) }
            )
            .navigationDestination(for: Step.self) { step in
                switch step {
                case .email:
                    EmailSignInScreen(signIn: signIn) { path.append(.code(email: $0)) }
                case .code(let email):
                    CodeScreen(email: email, signIn: signIn) {
                        path.append(.aboutYou(SignInIdentity(name: "", email: email)))
                    }
                case .aboutYou(let identity):
                    AboutYouScreen(name: identity.name) { form in finish(identity, form) }
                }
            }
        }
    }

    private func finish(_ identity: SignInIdentity, _ form: AboutYouForm) {
        guard let goal = form.goal, let experience = form.experience else { return }
        let athlete = Profile(context: context).create(
            name: form.savedName,
            account: Profile.Account(email: identity.email, appleUserID: identity.appleUserID),
            goal: goal,
            experience: experience
        )
        onFinished(athlete)
    }
}

#Preview {
    OnboardingFlow(signIn: OnDeviceSignIn()) { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
