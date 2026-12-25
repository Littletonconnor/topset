import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One program, week first: which week you're in and the selected week's days
/// as rows you tick through. A finished week says how it went under its days;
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

    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    @Query(ProgramQuery.changes()) var changes: [ChangeEntry]
    /// Only this program's weeks, so the screen's cost doesn't grow with history.
    @Query var workouts: [Workout]
    /// The workout running now: its bar above the tabs resumes it, so Start steps aside.
    @Query(WorkoutQuery.inProgress()) private var running: [Workout]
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
    /// The workouts done in each week, for the stacks.
    @State var doneByWeek: [Int] = []
    /// Where this week's days can go, for the menu a press and hold opens; nil for another week.
    @State var moves: WeekMoves?
    @State var toast: ToastMessage?
    @State private var editing = false
    @State private var confirmingDelete = false
    @State private var asking: AskTopic?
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
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header
                if startsLater {
                    startCard
                }
                if !program.isInUse {
                    finishedSection
                }
                if let plan, let calendar {
                    weekSection(plan, calendar: calendar)
                }
                if week == currentWeek, let ownSetsTaken { ownSetsNotice(ownSetsTaken) }
                weekFollowUp
                maxesSection
                if let change {
                    WaitingChange(proposal: change) { onRoute(.review(proposalID: change.id)) }
                }
                if !isActive || week == currentWeek { recapSection }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(program.name)
        .background(Palette.bg)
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
                Text(verbatim: "Delete \(program.name)?"), isPresented: $confirmingDelete, titleVisibility: .visible
            ) {
                Button("Delete program", role: .destructive) { onDelete(program) }
            } message: {
                Text("Its versions go too. Workouts you logged on it stay in History.")
            }
        }
        .safeAreaBar(edge: .bottom) {
            // Only over the week it starts in: looking ahead or back is not training.
            if isActive, running.isEmpty, week == currentWeek || startsLater, let next = nextDay {
                PrimaryButton("Start \(next.name)", systemImage: "play.fill", detail: nil) {
                    onRoute(.startDay(next))
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            } else if !program.isInUse {
                finishedDock
            }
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
    /// What the ⋯ menu holds.
    @ViewBuilder fileprivate var moreActions: some View {
        if isActive {
            if !connections.isEmpty {
                Button("Ask your AI to change it", systemImage: "sparkles") {
                    asking = .program(programID: program.id)
                }
            }
            if !startsLater {
                Button("Stop program", systemImage: "stop.circle") {
                    ProgramBook(context: context).stop(program)
                }
            }
        }
        Button("Change log", systemImage: "clock.arrow.circlepath", action: onChangeLog)
        Button("Copy into a new program", systemImage: "doc.on.doc") { onCopy(program) }
        Button("Delete program", systemImage: "trash", role: .destructive) { confirmingDelete = true }
    }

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
    }

    private func openConnectIfAsked() {
        guard connectAfterAsk else { return }
        connectAfterAsk = false
        onRoute(.connectAI)
    }

    private var change: Proposal? {
        guard isActive else { return nil }
        let now = Date.now
        return proposals.first { $0.kind == .programChange && $0.isPending(now: now) }
    }
}
