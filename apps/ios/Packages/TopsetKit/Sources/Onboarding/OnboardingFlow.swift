import Store
import SwiftData
import SwiftUI

/// First run: Welcome, sign-in, then the two required questions. Everything
/// else (Health, notifications, connecting an AI) is optional and lives in
/// Settings until those features ship. Saving the profile ends onboarding;
/// `AppFeature` watches for it.
public struct OnboardingFlow: View {
    enum Step: Hashable {
        case email
        case aboutYou(SignInIdentity)
    }

    private let onFinished: (Athlete) -> Void
    @Environment(\.modelContext) private var context
    @State private var path: [Step] = []

    public init(onFinished: @escaping (Athlete) -> Void) {
        self.onFinished = onFinished
    }

    public var body: some View {
        NavigationStack(path: $path) {
            WelcomeScreen(
                onSignedIn: { path.append(.aboutYou($0)) },
                onEmail: { path.append(.email) }
            )
            .navigationDestination(for: Step.self) { step in
                switch step {
                case .email:
                    EmailSignInScreen { path.append(.aboutYou($0)) }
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
            email: identity.email,
            appleUserID: identity.appleUserID,
            goal: goal,
            experience: experience
        )
        onFinished(athlete)
    }
}

#Preview {
    OnboardingFlow { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
