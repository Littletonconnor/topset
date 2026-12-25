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
        case .connectAI, .connectApp, .signIn:
            if sheet == .signIn || !athlete.hasAccount {
                SignInSheet(signIn: signIn, reason: sheet == .signIn ? .account : .connectAI) {
                    if sheet == .signIn { self.sheet = nil }
                }
            } else if case .connectApp(let client) = sheet {
                ConnectAIFlow(client: client)
            } else {
                ConnectAIFlow()
            }
        case .importHistory: ImportHistoryFlow()
        case .importFile(let url): ImportHistoryFlow(file: url)
        case .report(let id): closable(ReportLookupScreen(id: id))
        case .whatsNext(let review):
            WhatsNextScreen(
                review: review,
                onNew: { start in
                    programAfterSheet = start
                    self.sheet = nil
                }, onClose: { self.sheet = nil })
        case .coach(let review):
            CoachScreen(
                review: review,
                onClose: { taken in
                    // A fix taken shows on the week it came from, with its Undo.
                    if taken { openWeek(review.week) } else { self.sheet = nil }
                }, onConnect: { self.sheet = .connectAI })
        case .bringUp(let id): BringUpFlow(programID: id) { self.sheet = nil }
        case .ownSets(let find):
            OwnSetsScreen(find: find) { taken in
                // The change shows on this week of the program, with its Undo.
                if taken { openThisWeek() } else { self.sheet = nil }
            }
        case .maxSteps(let steps): MaxStepsScreen(steps: steps) { self.sheet = nil }
        case .weight(let page): WeightFlow(page) { self.sheet = nil }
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
        case .friendInvite(let code):
            FriendInviteSheet(
                code: code, sync: sync, onSignIn: { self.sheet = .signIn }, onAdded: { selection = .home })
        case .challengeResult(let id): RaceResultScreen(resultID: id, sync: sync)
        case .exercise(let id): exerciseSheet(id, day: nil)
        case .exerciseDay(let id, let day): exerciseSheet(id, day: day)
        }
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
    /// app), which opens the import.
    func openURL(_ url: URL) {
        if url.isFileURL {
            sheet = .importFile(url)
        } else if let link = DeepLink(url: url) {
            open(link)
        }
    }

    /// An export the share extension saved while Topset was closed opens the
    /// import once Topset is in front and nothing else is open. The file
    /// stays in the App Group while a sheet or the workout is up, and is
    /// moved off the main thread.
    func openSharedImport() async {
        guard sheet == nil, workout == nil else { return }
        let taken = await Task.detached(priority: .userInitiated) { () -> Result<URL?, any Error> in
            Result { try SharedImport.take() }
        }.value
        switch taken {
        case .success(let url?):
            Diagnostics.note("shared export opened", area: "import")
            if sheet == nil, workout == nil { sheet = .importFile(url) } else { pendingImport = url }
        case .success(nil): break
        case .failure(let error):
            Diagnostics.report(error, area: "import")
        }
    }

    /// A shared export taken while something opened meanwhile waits for it to close.
    func openPendingImport() {
        guard sheet == nil, workout == nil, let url = pendingImport else { return }
        pendingImport = nil
        sheet = .importFile(url)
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
    /// Connect your AI, opened on one app's steps.
    case connectApp(AIClient)
    case importHistory
    /// An export shared to Topset from another app.
    case importFile(URL)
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
    /// "What's next?", in the program's last week, from Today or the program.
    case whatsNext(WeeklyCheckIn)
    /// The one thing to fix after a week, from Today.
    case coach(WeeklyCheckIn)
    /// Bring up a muscle, from the program or Today.
    case bringUp(String)
    /// The number of sets a muscle did best on, from Today.
    case ownSets(OwnSetsFind)
    /// Maxes that step up after the weeks they held for, from Today.
    case maxSteps(MaxSteps)
    /// Which way body weight should go, or the fix once its pace is off, from Today.
    case weight(WeightFlow.Page)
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
    /// A race's result page, from its notification.
    case challengeResult(String)

    var id: Self { self }
}
