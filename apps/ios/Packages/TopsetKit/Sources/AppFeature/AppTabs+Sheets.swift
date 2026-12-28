import Activities
import DesignSystem
import Friends
import History
import Logging
import Onboarding
import Programs
import Proposals
import Settings
import Store
import SwiftUI

extension AppTabs {
    /// What each sheet shows. Screens without their own navigation get a
    /// stack and a button to close them.
    @ViewBuilder
    func content(for sheet: AppSheet) -> some View {
        switch sheet {
        case .review(let id): ProposalReviewScreen(proposalID: id, onRoute: open)
        case .editProposal(let id): ProposalEditorScreen(proposalID: id)
        // An AI reaches training through the account: without one, sign in
        // first, and the sheet turns into Connect your AI once it's there.
        case .signInFor(let link):
            SignInSheet(signIn: signIn, reason: .init(for: athlete)) {
                self.sheet = nil
                open(link)
            }
        case .connectAI, .connectApp, .signIn:
            if sheet == .signIn || !athlete.hasAccount {
                SignInSheet(signIn: signIn, reason: sheet == .signIn ? .init(for: athlete) : .connectAI) {
                    if sheet == .signIn { self.sheet = nil }
                }
            } else if case .connectApp(let client) = sheet {
                ConnectAIFlow(client: client)
            } else {
                ConnectAIFlow()
            }
        case .aboutYou: AboutYouSheet(athlete: athlete)
        case .importHistory: ImportHistoryFlow(onAdded: show)
        case .importStopped(let arrival): closable(ImportStoppedScreen(arrival) { self.sheet = nil })
        case .report(let id): closable(ReportLookupScreen(id: id))
        case .week(let review):
            WeekPage(
                review: review,
                onNew: { start in
                    programAfterSheet = start
                    self.sheet = nil
                }, onClose: { self.sheet = nil }, onConnect: { self.sheet = .connectAI },
                onWeight: { self.sheet = .weight })
        case .bringUp(let id): BringUpFlow(programID: id) { self.sheet = nil }
        case .maxDay: MaxDayFlow { self.sheet = nil }
        case .goals: GoalsFlow { self.sheet = nil }
        case .ownSets(let find):
            OwnSetsScreen(find: find) { taken in
                // The change shows on this week of the program, with its Undo.
                if taken { openThisWeek() } else { self.sheet = nil }
            }
        case .maxSteps(let steps): MaxStepsScreen(steps: steps) { self.sheet = nil }
        case .weight: WeightFlow { self.sheet = nil }
        case .wayBack(let id): WayBackScreen(exerciseID: id) { self.sheet = nil }
        case .recap(let period): closable(RecapScreen(period: period))
        case .firstMonth: closable(FirstMonthScreen())
        case .body: BodyFlow(permissions: permissions) { self.sheet = nil }
        case .gym: GymFlow(athlete: athlete) { self.sheet = nil }
        case .health:
            NavigationStack {
                HealthPrimerScreen(athlete: athlete, request: allowHealth) { self.sheet = nil }
            }
        case .addCardio: AddCardioSheet()
        case .cardio:
            CardioSheet(onStart: { runAfterSheet = RunStart(activity: $0) }, onPast: { pastCardioNext = true })
        case .changeLog: closable(ChangeLogScreen { id in self.sheet = .review(id) })
        case .addFriends: AddFriendsSheet(sync: sync) { self.sheet = .signIn }
        case .friendInvite(let code): friendInvite(code)
        case .sharedProgram(let code): sharedProgram(code)
        case .challengeResult(let id): RaceResultScreen(resultID: id, sync: sync)
        case .exercise(let id): exerciseSheet(id, day: nil)
        case .exerciseDay(let id, let day): exerciseSheet(id, day: day)
        }
    }

    private func friendInvite(_ code: String) -> some View {
        FriendInviteSheet(
            code: code, sync: sync, onSignIn: { sheet = .signInFor(.friend(code)) }, onAdded: { selection = .home })
    }

    private func sharedProgram(_ code: String) -> some View {
        SharedProgramSheet(
            code: code, sync: sync, onSignIn: { sheet = .signInFor(.sharedProgram(code)) },
            onOpen: { selection = .programs })
    }

    /// An exercise's history, opened on a day when one is given.
    private func exerciseSheet(_ id: String, day: String?) -> some View {
        NavigationStack {
            ExerciseScreen(exerciseID: id, day: day)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { self.sheet = nil }
                    }
                }
        }
    }

    /// A `topset://` link, or a file shared to Topset (an export from another
    /// app), whose workouts go straight in.
    func openURL(_ url: URL) {
        if url.isFileURL {
            Task { await bringIn(url) }
        } else if let link = DeepLink(url: url) {
            open(link)
        }
    }

    /// The Cardio sheet asked for the live screen, or for Add past cardio:
    /// either opens once the start sheet has gone.
    func afterSheet() {
        zoomSource = nil
        if workoutAfterSheet {
            workoutAfterSheet = false
            workout = WorkoutLog(context: context).activeWorkout()
        } else if let start = programAfterSheet {
            programAfterSheet = nil
            selection = .programs
            programStart = start
        } else if let start = runAfterSheet {
            runAfterSheet = nil
            let gate = runHealth
            runHealth = nil
            if let gate, gate.needsAsking {
                Task {
                    await gate.ask()
                    openRun(start)
                }
            } else {
                openRun(start)
            }
        } else if pastCardioNext {
            pastCardioNext = false
            sheet = .addCardio
        } else {
            openWaitingRun()
        }
    }

    private func closable(_ screen: some View) -> some View {
        NavigationStack {
            screen.toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { self.sheet = nil }
                }
            }
        }
    }
}

/// Screens AppFeature opens over the tabs for any feature that asks.
enum AppSheet: Identifiable, Hashable {
    case review(String)
    case editProposal(String)
    case exercise(String)
    /// An exercise's history opened on one day, that day's sets first.
    case exerciseDay(String, day: String)
    case connectAI
    /// Sign in, for a lifter who started without an account.
    case signIn
    /// Sign in to use a friend's link: the link opens again once the account is there.
    case signInFor(DeepLink)
    /// Connect your AI, opened on one app's steps.
    case connectApp(AIClient)
    /// What the lifter trains for and how long they have lifted, from Today.
    case aboutYou
    case importHistory
    /// A shared export that brought nothing in, and why.
    case importStopped(HistoryImporter.Arrival)
    case changeLog
    case report(String)
    /// Body weight, measurements and photos.
    case body
    /// The lifter's gym, from Today.
    case gym
    /// Apple Health, once the first workout is done.
    case health
    /// Type in past cardio that nothing recorded.
    case addCardio
    /// Start any cardio, from Train.
    case cardio
    /// How a week went, from Today, Workout complete, its notification or the program.
    case week(WeeklyCheckIn)
    /// Bring up a muscle, from the program.
    case bringUp(String)
    /// A day to test the big lifts, and the weeks to it, from Train or Today.
    case maxDay
    /// The running program's goals, from Today.
    case goals
    /// The number of sets a muscle did best on. How a week went opens its own; this one is for screenshots.
    case ownSets(OwnSetsFind)
    /// Maxes that step up after the weeks they held for. How a week went opens its own; this one is for screenshots.
    case maxSteps(MaxSteps)
    /// Which way body weight should go, from how a week went.
    case weight
    /// A lift that hurt, on its way back, from Today.
    case wayBack(String)
    /// A finished month's or year's recap, from Today.
    case recap(RecapPeriod)
    /// A new lifter's first month, from Today.
    case firstMonth
    /// Your friend link, QR code and what friends see.
    case addFriends
    /// "Add Sam as a friend?", from a friend link's code.
    case friendInvite(String)
    /// A friend's program, from its link's code.
    case sharedProgram(String)
    /// A race's result page, from its notification.
    case challengeResult(String)

    var id: Self { self }
}
