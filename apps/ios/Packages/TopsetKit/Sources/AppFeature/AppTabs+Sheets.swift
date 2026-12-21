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
        case .checkIn(let checkIn): closable(CheckInScreen(checkIn: checkIn, onRoute: open))
        case .body: BodyFlow(permissions: permissions) { self.sheet = nil }
        case .logRun: LogRunSheet()
        case .startRun:
            StartRunSheet(
                onStart: { walking, treadmill in runAfterSheet = RunStart(walking: walking, treadmill: treadmill) },
                onPastRun: { pastRunNext = true })
        case .changeLog: closable(ChangeLogScreen { id in self.sheet = .review(id) })
        case .addFriends: AddFriendsSheet(sync: sync) { self.sheet = .signIn }
        case .friendInvite(let code):
            FriendInviteSheet(
                code: code, sync: sync, onSignIn: { self.sheet = .signIn }, onAdded: { selection = .home })
        case .challengeResult(let id): ChallengeResultLookup(resultID: id, sync: sync)
        case .day(let key, let date): DaySheet(key: key, date: date) { againAfterSheet = $0 }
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

    /// Start a run or walk asked for the live screen, or Add a past run for Log a run:
    /// either opens once the start sheet has gone.
    func afterSheet() {
        zoomSource = nil
        if let past = againAfterSheet {
            againAfterSheet = nil
            startAgain(past)
        } else if let start = runAfterSheet {
            runAfterSheet = nil
            Task { await startRun(start) }
        } else if pastRunNext {
            pastRunNext = false
            sheet = .logRun
        }
    }

    /// Health's sheet comes first when iOS would still show it: runs and heart
    /// rate came after many lifters allowed Health, and without them a walk
    /// reads no heart rate from the Watch. The run starts once they answer.
    private func startRun(_ start: RunStart) async {
        if await permissions.healthNeedsAsking() { await permissions.requestHealth() }
        guard run == nil else { return }
        run = LiveRun(start)
        runShown = true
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
    /// One day's lifts, from Today's card once the day is done.
    case day(String, date: Date)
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
    /// Type in a past run or walk that nothing recorded.
    case logRun
    /// Start a tracked run or walk, from Programs.
    case startRun
    /// A week's check-in, from Today or a link.
    case checkIn(WeeklyCheckIn)
    /// Your friend link, QR code and what friends see.
    case addFriends
    /// "Add Sam as a friend?", from a friend link's code.
    case friendInvite(String)
    /// A challenge's result page, from its notification.
    case challengeResult(String)

    var id: Self { self }
}
