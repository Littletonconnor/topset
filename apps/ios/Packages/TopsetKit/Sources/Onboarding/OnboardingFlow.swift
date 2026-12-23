import Store
import SwiftData
import SwiftUI

/// First run: Welcome, sign-in (Apple, or email and a 6-digit code, or none
/// yet), the two required questions, then the skippable setup steps: your
/// week, your gym, how weights go up, the Health and notification primers,
/// Connect your AI (once there is an account) and the first program. Every answer saves as Continue is tapped, and the
/// athlete keeps the step to reopen on, so quitting mid-way resumes there.
/// Finishing the last step ends onboarding; `AppFeature` watches for it.
public struct OnboardingFlow: View {
    enum Route: Hashable {
        case email
        case code(email: String)
        case aboutYou(SignInIdentity)
        case setup(SetupStep)
        case connect(AIClient)
        case connected(connectionID: String)
    }

    private let signIn: any SignInService
    private let permissions: SystemPermissions
    private let onFinished: (OnboardingResult) -> Void
    /// The step setup reopened on, or nil to start at Welcome. Kept from the
    /// first render, so creating the athlete mid-flow doesn't swap the root.
    @State private var resumeStep: SetupStep?

    @Environment(\.modelContext) private var context
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var path: [Route] = []

    /// - Parameters:
    ///   - resumeStep: the athlete's unfinished setup step, to reopen on it.
    ///   - signIn: the account service: `SupabaseSignIn`, or `OnDeviceSignIn` in previews.
    ///   - permissions: the system prompts the primers lead to.
    ///   - onFinished: called once, as setup ends, with where to go next.
    public init(
        resumeStep: SetupStep?,
        signIn: any SignInService,
        permissions: SystemPermissions,
        onFinished: @escaping (OnboardingResult) -> Void
    ) {
        _resumeStep = State(initialValue: resumeStep)
        self.signIn = signIn
        self.permissions = permissions
        self.onFinished = onFinished
    }

    public var body: some View {
        NavigationStack(path: $path) {
            root
                .navigationDestination(for: Route.self, destination: destination)
        }
        .onAppear(perform: openTour)
    }

    /// Debug builds launched with -TopsetScreen signin-<page> open that sign-in screen.
    private func openTour() {
        let email = "sam@icloud.com"
        switch ScreenTour.page(in: "signin") {
        case "email": path = [.email]
        case "code": path = [.email, .code(email: email)]
        case "about": path = [.aboutYou(SignInIdentity(name: "Sam", email: email))]
        default: break
        }
    }

    @ViewBuilder
    private var root: some View {
        if let resumeStep, let athlete = athletes.first {
            screen(for: resumeStep, athlete: athlete)
        } else {
            WelcomeScreen(
                signIn: signIn,
                onSignedIn: { signedIn($0) },
                onEmail: { path.append(.email) },
                onWithout: { path.append(.aboutYou(SignInIdentity(name: "", email: nil))) }
            )
        }
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .email:
            EmailSignInScreen(signIn: signIn) { path.append(.code(email: $0)) }
        case .code(let email):
            CodeScreen(email: email, signIn: signIn) {
                signedIn(SignInIdentity(name: "", email: email))
            }
        case .aboutYou(let identity):
            AboutYouScreen(name: identity.name) { form in aboutYouDone(identity, form) }
        case .setup(let step):
            if let athlete = athletes.first {
                screen(for: step, athlete: athlete)
            }
        case .connect(let client):
            ConnectStepsScreen(
                client: client,
                onLater: { advance(past: .connectAI) },
                onConnected: { path.append(.connected(connectionID: $0.id)) }
            )
        case .connected(let id):
            ConnectedScreen(
                connectionID: id,
                onContinue: { advance(past: .connectAI) },
                onConnectAnother: { popToAppChooser() }
            )
        }
    }

    private func screen(for step: SetupStep, athlete: Athlete) -> some View {
        stepScreen(for: step, athlete: athlete)
            .onAppear {
                Diagnostics.note("setup step shown", area: "onboarding", ["step": .name(step.rawValue)])
            }
    }

    @ViewBuilder
    private func stepScreen(for step: SetupStep, athlete: Athlete) -> some View {
        let next = { advance(past: step) }
        switch step {
        case .week: YourWeekScreen(athlete: athlete, onDone: next)
        case .gym: YourGymScreen(athlete: athlete, onDone: next)
        case .progression: ProgressionScreen(athlete: athlete, onDone: next)
        case .health: HealthPrimerScreen(athlete: athlete, request: permissions.requestHealth, onDone: next)
        case .notifications:
            NotificationsPrimerScreen(athlete: athlete, request: permissions.requestNotifications, onDone: next)
        case .connectAI:
            ConnectAIScreen(onChoose: { path.append(.connect($0)) }, onLater: next)
        case .importHistory:
            ImportStepScreen(secondary: "Not now", onDone: next)
        case .firstProgram:
            FirstProgramScreen { result in
                Diagnostics.note("setup step finished", area: "onboarding", ["step": .name(step.rawValue)])
                onFinished(result)
                Profile(context: context).finish(.firstProgram, for: athlete)
            }
        }
    }

    /// A returning lifter's profile came back with sign-in, so setup is done
    /// and the tabs open in its place; a new lifter answers About you.
    private func signedIn(_ identity: SignInIdentity) {
        let current = Profile(context: context).current()
        let returning = current != nil && current?.setupStep == nil
        Diagnostics.note("signed in", area: "auth", ["returning": .bool(returning)])
        if returning { return }
        path.append(.aboutYou(identity))
    }

    private func aboutYouDone(_ identity: SignInIdentity, _ form: AboutYouForm) {
        guard let goal = form.goal, let experience = form.experience else { return }
        let athlete = Profile(context: context).create(
            name: form.savedName,
            account: Profile.Account(
                email: identity.email, appleUserID: identity.appleUserID, athleteID: signIn.athleteID
            ),
            goal: goal,
            experience: experience
        )
        if let step = athlete.setupStep { open(step) }
    }

    /// Back to Choose your app, to connect a second one.
    private func popToAppChooser() {
        while let last = path.last, last != .setup(.connectAI) {
            path.removeLast()
        }
    }

    /// Saves that the step is done and opens the next one.
    private func advance(past step: SetupStep) {
        guard let athlete = athletes.first else {
            Diagnostics.note("setup step blocked", area: "onboarding", ["step": .name(step.rawValue)])
            return
        }
        Diagnostics.note("setup step finished", area: "onboarding", ["step": .name(step.rawValue)])
        Profile(context: context).finish(step, for: athlete)
        if let next = step.next(for: athlete.experience, hasAccount: athlete.hasAccount) { open(next) }
    }

    /// Opens a step once, however many times Continue is tapped as it slides in.
    private func open(_ step: SetupStep) {
        guard path.last != .setup(step) else { return }
        path.append(.setup(step))
    }
}

#Preview {
    OnboardingFlow(resumeStep: nil, signIn: OnDeviceSignIn(), permissions: .none) { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
