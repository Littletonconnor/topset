import Store
import SwiftData
import SwiftUI
import Training

/// First run, short enough to lift within a minute: Welcome, sign-in (Apple,
/// or email and a 6-digit code, or none yet), the two required questions, then
/// the first program or a workout straight away. Everything else is asked when
/// it helps: Today offers practice, old workouts, the gym and an AI, iOS asks
/// about notifications at the first rest, and Apple Health comes after the
/// first workout. Answers save as Continue is tapped and the athlete keeps the
/// step to reopen on, so quitting mid-way resumes there. Finishing the last
/// step ends onboarding; `AppFeature` watches for it.
public struct OnboardingFlow: View {
    enum Route: Hashable {
        case email
        case code(email: String)
        case aboutYou(SignInIdentity)
        case firstProgram
    }

    private let signIn: any SignInService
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
    ///   - onFinished: called once, as setup ends, with where to go next.
    public init(
        resumeStep: SetupStep?,
        signIn: any SignInService,
        onFinished: @escaping (OnboardingResult) -> Void
    ) {
        _resumeStep = State(initialValue: resumeStep)
        self.signIn = signIn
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
            AboutYouScreen(form: AboutYouForm(name: identity.name)) { form in aboutYouDone(identity, form) }
        case .firstProgram:
            if let athlete = athletes.first { firstProgram(athlete) }
        }
    }

    @ViewBuilder
    private func screen(for step: SetupStep, athlete: Athlete) -> some View {
        switch step {
        case .aboutYou:
            AboutYouScreen(form: AboutYouForm(athlete)) { form in
                save(form, for: SignInIdentity(name: "", email: nil))
                finish(.aboutYou, for: athlete)
                openFirstProgram()
            }
            .onAppear { note("setup step shown", .aboutYou) }
        case .firstProgram:
            firstProgram(athlete)
        }
    }

    private func firstProgram(_ athlete: Athlete) -> some View {
        FirstProgramScreen { result in
            onFinished(result)
            finish(.firstProgram, for: athlete)
        }
        .onAppear { note("setup step shown", .firstProgram) }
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
        guard save(form, for: identity) else { return }
        openFirstProgram()
    }

    /// Makes the lifter's record from the answers, or updates it when there is one.
    @discardableResult
    private func save(_ form: AboutYouForm, for identity: SignInIdentity) -> Bool {
        guard let goal = form.goal, let experience = form.experience else { return false }
        Profile(context: context).create(
            name: form.savedName,
            account: Profile.Account(
                email: identity.email, appleUserID: identity.appleUserID, athleteID: signIn.athleteID
            ),
            goal: goal,
            experience: experience
        )
        return true
    }

    private func finish(_ step: SetupStep, for athlete: Athlete) {
        note("setup step finished", step)
        Profile(context: context).finish(step, for: athlete)
    }

    /// Opens the first program once, however many times Continue is tapped as it slides in.
    private func openFirstProgram() {
        guard path.last != .firstProgram else { return }
        path.append(.firstProgram)
    }

    private func note(_ message: StaticString, _ step: SetupStep) {
        Diagnostics.note(message, area: "onboarding", ["step": .name(step.rawValue)])
    }
}

#Preview {
    OnboardingFlow(resumeStep: nil, signIn: OnDeviceSignIn()) { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
