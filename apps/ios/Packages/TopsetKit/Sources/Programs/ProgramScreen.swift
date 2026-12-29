import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One program, week first: which week you're in and the selected week's days
/// as rows you tick through. A finished week opens how it went from under its days;
/// this week and the ones ahead keep the program's goals behind a row. Then a
/// waiting change from your AI. A day
/// opens its exercises; Edit opens the editor; Start begins the
/// next planned day; ⋯ stops it, keeping its place. Before it starts, its
/// start date can move; once stopped or finished, it shows what the run came
/// to, picks up again at the week it stopped in, or runs again from week 1.
struct ProgramScreen: View {
    let program: Program
    let onRoute: (ProgramsRoute) -> Void
    /// Leaves this screen, then deletes the program.
    let onDelete: (Program) -> Void
    let onCopy: (Program) -> Void
    let onRunAgain: (Program) -> Void
    /// Opens every program's change log.
    let onChangeLog: () -> Void

    @Environment(\.modelContext) var context
    @Environment(\.skyTime) var skyTime

    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) var connections: [AIConnection]
    @Query(ProgramQuery.changes()) var changes: [ChangeEntry]
    /// Only this program's weeks, so the screen's cost doesn't grow with history.
    @Query var workouts: [Workout]
    /// The workout running now: its bar above the tabs resumes it, so Start steps aside.
    @Query(WorkoutQuery.inProgress()) var running: [Workout]
    @State var week = 1
    /// This week when the screen last followed the calendar: once a day rolls
    /// into the next week, the selection moves with it unless the lifter
    /// picked another week.
    @State var followedWeek: Int?
    @Environment(\.scenePhase) private var scenePhase
    @State var openDay: ProgramDay?
    /// The selected week's days as their workouts would open, by day key: worked out when what they read changes.
    @State var openings: [String: OpeningDay] = [:]
    /// The top set of each of the selected week's days done, by day key.
    @State var results: [String: String] = [:]
    /// The day Start opens, worked out when the day turns or what it reads changes, never in `body`.
    @State var nextDay: ProgramDay?
    /// The workouts done in each week, for the pins, and those with a new best.
    @State var doneByWeek: [Int] = []
    @State var bestByWeek: [Int] = []
    /// "2026-12-22" for each day of the program with a new best, read off the main actor.
    @State var bestDays: Set<String> = []
    /// A week was picked on a finished program, whose days show only then.
    @State var hasPickedWeek = false
    /// Every phase of a program that has several, read with `doneByWeek`.
    @State var phases: ProgramPhases?
    @State var openPhase: OpenedWeek?
    /// Where this week's days can go, for the menu a press and hold opens; nil for another week.
    @State var moves: WeekMoves?
    @State var toast: ToastMessage?
    @State private var editing = false
    @State var confirmingDelete = false
    @State var confirmingAlone = false
    @State var asking: AskTopic?
    @State private var connectAfterAsk = false
    /// What a finished program's run came to, counted when the screen opens.
    @State var run: ProgramRun?
    /// The week a stopped program picks up at; nil while it runs, or once no week is left.
    @State var resumeAt: Int?
    @State var confirmingResume = false
    @State var showingVersions = false
    /// The program's recap, worked out when the workouts change.
    @State var recap: BlockRecap?
    /// A start date just picked; the program moves to it.
    @State var pickedStart: Date?
    @State var showingGoals = false
    /// The Goals row's line, worked out when the goals or the program's dates change, never in `body`.
    @State var goalsText = ""
    /// The row for bringing up a muscle, read when the program changes, never in `body`.
    @State var bringUp = BringUpRow.none
    /// A muscle just moved to its own best number of sets, while that is news.
    @State var ownSetsTaken: OwnSetsMemory.Taken?
    /// The newest week ready to look back on: this one once its last workout is done.
    @State var doneThrough = 0
    /// The program's last week while it runs, which asks what's next; nil before it.
    @State var lastWeek: WeeklyCheckIn?
    /// When the lifter last answered what's next, so its row says so.
    @AppStorage(BlockReviewer.answeredAtKey) var nextAnsweredAt = 0.0
    /// The week to open on, from Today; nil opens on this week.
    private let startWeek: Int?
    /// This program's goals, in the order they were set.
    @Query var blockGoals: [LifterGoal]

    init(
        program: Program, startWeek: Int? = nil, onRoute: @escaping (ProgramsRoute) -> Void,
        onDelete: @escaping (Program) -> Void,
        onCopy: @escaping (Program) -> Void, onRunAgain: @escaping (Program) -> Void,
        onChangeLog: @escaping () -> Void
    ) {
        self.program = program
        self.startWeek = startWeek
        self.onRoute = onRoute
        self.onDelete = onDelete
        self.onCopy = onCopy
        self.onRunAgain = onRunAgain
        self.onChangeLog = onChangeLog
        let span = program.calendar?.interval ?? DateInterval(start: .now, duration: 0)
        _workouts = Query(WorkoutQuery.completed(in: span))
        _blockGoals = Query(CheckInBuilder.goalQuery(program.id))
    }

    var body: some View {
        let plan = program.current?.plan
        let calendar = program.calendar
        SkyPage(title: program.name, light: light, spacing: Space.s5) { place in
            header(place)
        } rest: {
            if startsLater, !isPhaseAhead {
                startCard
            }
            if showsDays, let plan, let calendar {
                weekSection(plan, calendar: calendar)
            }
            if week == currentWeek, let ownSetsTaken { ownSetsNotice(ownSetsTaken) }
            if !isActive || week == currentWeek { recapSection }
            if !program.isInUse {
                changeLogRow
            }
            phasesSection
            weekFollowUp
            maxesSection
            waitingChange
        }
        // Before the dock, so the toast sits above Start and never on it.
        .toast($toast)
        .toolbar {
            if program.isInUse {
                Button("Edit") { editing = true }
            }
            MoreMenu {
                moreActions
            }
            // On the button that asked, so iOS points the dialog at More.
            .confirmationDialog(
                Text(verbatim: "Delete \(deletedName)?"), isPresented: $confirmingDelete, titleVisibility: .visible
            ) {
                Button("Delete program", role: .destructive) { onDelete(program) }
            } message: {
                Text("Its versions go too. Workouts you logged on it stay in History.")
            }
            .stopsTogether(program, isAsked: $confirmingAlone, onRoute: onRoute)
        }
        .safeAreaBar(edge: .bottom) {
            dock
        }
        .sheet(isPresented: $editing) {
            EditProgramScreen(program: program)
        }
        .sheet(item: $asking, onDismiss: openConnectIfAsked) { topic in
            AskAISheet(topic: topic) {
                connectAfterAsk = true
                asking = nil
            }
        }
        .navigationDestination(item: $openDay) { day in
            dayScreen(day)
        }
        .navigationDestination(item: $openPhase) { phaseScreen($0) }
        .navigationDestination(isPresented: $showingGoals) { GoalsScreen(program: program) }
        .onChange(of: pickedStart) {
            guard let pickedStart else { return }
            ProgramBook(context: context).start(program, on: pickedStart)
            showThisWeek()
        }
        .navigationDestination(isPresented: $showingVersions) {
            ProgramHistoryScreen(program: program, entries: changes)
        }
        .task(id: recapKey) { await loadRecap() }
        .task(id: openingsKey) { loadOpenings() }
        .task(id: recapKey) { await loadBests() }
        .task(id: goalsKey) { await loadGoals() }
        .onAppear(perform: appear)
        .onChange(of: isActive) {
            showThisWeek()
            countRun()
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active { followToday() }
        }
        .task {
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) { followToday() }
        }
    }
}

extension ProgramScreen {
    var isActive: Bool { program.status == .active }

    /// In use but before its first day: one start card in place of the week bar's card.
    var startsLater: Bool { program.isInUse && program.calendar?.hasStarted() == false }

    private func appear() {
        // Back from a page of this week or another, the week stays picked.
        if followedWeek == nil {
            showThisWeek()
            if let startWeek { week = startWeek }
        } else {
            followToday()
        }
        countRun()
        // One stopped part of the way opens on the week it goes on from.
        if startWeek == nil, !hasPickedWeek, let resumeAt { week = resumeAt }
    }

    private func openConnectIfAsked() {
        guard connectAfterAsk else { return }
        connectAfterAsk = false
        onRoute(.connectAI)
    }

    @ViewBuilder private var waitingChange: some View {
        if let change {
            WaitingChange(proposal: change) { onRoute(.review(proposalID: change.id)) }
        }
    }

    /// A phase ahead goes on its own; deleting any other takes the ones that wait for it too.
    private var deletedName: String { isPhaseAhead ? program.phase?.name ?? program.name : program.name }

    private var change: Proposal? {
        guard isActive else { return nil }
        let now = Date.now
        return proposals.first { $0.kind == .programChange && $0.isPending(now: now) }
    }
}
