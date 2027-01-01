import Store
import SwiftData
import SwiftUI

/// First run is making an account and nothing else: Welcome, then sign-in
/// with Apple, with email and a 6-digit code, or not yet. Today opens as soon
/// as the lifter's record exists, and everything else is asked there or where
/// it helps: Get set up offers their goal, old workouts, the gym and an AI,
/// Find my program asks what a program needs, iOS asks about notifications at
/// the first rest, and Apple Health comes after the first workout.
public struct OnboardingFlow: View {
    enum Route: Hashable {
        case email
        case code(email: String)
    }

    private let signIn: any SignInService
    private let hasInvite: Bool
    private let onPaste: (String) -> Bool

    @Environment(\.modelContext) private var context
    @State private var path: [Route] = []

    /// - Parameters:
    ///   - signIn: the account service: `SupabaseSignIn`, or `OnDeviceSignIn` in previews.
    ///   - hasInvite: a friend's link is kept, to open once there is a lifter.
    ///   - onPaste: keeps the friend's link in what was pasted, and says whether there was one.
    public init(signIn: any SignInService, hasInvite: Bool, onPaste: @escaping (String) -> Bool) {
        self.signIn = signIn
        self.hasInvite = hasInvite
        self.onPaste = onPaste
    }

    public var body: some View {
        NavigationStack(path: $path) {
            WelcomeScreen(
                signIn: signIn,
                invite: InviteRow(isSaved: hasInvite, onPaste: onPaste),
                onSignedIn: { signedIn($0) },
                onEmail: { path.append(.email) },
                onWithout: { signedIn(SignInIdentity(name: "", email: nil)) }
            )
            .navigationDestination(for: Route.self, destination: destination)
        }
        .onAppear(perform: openTour)
        // Read while they look at Welcome, so someone starting without an account isn't shown Today first.
        .task { await signIn.readSwitches() }
    }

    /// Debug builds launched with -TopsetScreen signin-<page> open that sign-in screen.
    private func openTour() {
        switch ScreenTour.page(in: "signin") {
        case "email": path = [.email]
        case "code": path = [.email, .code(email: "sam@icloud.com")]
        default: break
        }
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .email:
            EmailSignInScreen(
                signIn: signIn, onCodeSent: { path.append(.code(email: $0)) },
                onPasskey: { signedIn(SignInIdentity(name: "", email: $0.email)) })
        case .code(let email):
            CodeScreen(email: email, signIn: signIn) {
                signedIn(SignInIdentity(name: "", email: email))
            }
        }
    }

    /// Makes a new lifter's record, which opens the tabs. A returning lifter's
    /// profile came back with sign-in, so theirs is already here.
    private func signedIn(_ identity: SignInIdentity) {
        let profile = Profile(context: context)
        let returning = profile.current() != nil
        let athlete = profile.create(
            name: identity.name,
            account: Profile.Account(
                email: identity.email, appleUserID: identity.appleUserID, athleteID: signIn.athleteID))
        Diagnostics.note(
            "signed in", area: "auth", ["returning": .bool(returning), "has_account": .bool(athlete.hasAccount)])
    }
}

#Preview {
    OnboardingFlow(signIn: OnDeviceSignIn(), hasInvite: false, onPaste: { _ in false })
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
