import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One program: where you are in the block, the selected week's days as
/// rows you tick through, a waiting change from your AI, and what the plan
/// is. A day opens its exercises; Edit opens the editor; Start begins the
/// next planned day. Before it starts, its start date can move; once
/// finished, it shows what the run came to and can run again or be copied.
struct ProgramScreen: View {
    let program: Program
    let onRoute: (ProgramsRoute) -> Void
    /// Leaves this screen, then deletes the program.
    let onDelete: (Program) -> Void
    let onCopy: (Program) -> Void
    let onRunAgain: (Program) -> Void

    @Environment(\.modelContext) var context

    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    @Query(ProgramQuery.changes()) var changes: [ChangeEntry]
    /// Only this program's weeks, so the screen's cost doesn't grow with history.
    @Query var workouts: [Workout]
    /// The workout running now: its bar above the tabs resumes it, so Start steps aside.
    @Query(WorkoutQuery.inProgress()) private var running: [Workout]
    @State var week = 1
    @State var openDay: ProgramDay?
    @State private var editing = false
    @State private var confirmingDelete = false
    @State private var asking: AskTopic?
    @State private var connectAfterAsk = false
    /// What a finished program's run came to, counted when the screen opens.
    @State var run: ProgramRun?
    @State var showingVersions = false
    /// A start date just picked; the program moves to it.
    @State var pickedStart: Date?

    init(
        program: Program, onRoute: @escaping (ProgramsRoute) -> Void, onDelete: @escaping (Program) -> Void,
        onCopy: @escaping (Program) -> Void, onRunAgain: @escaping (Program) -> Void
    ) {
        self.program = program
        self.onRoute = onRoute
        self.onDelete = onDelete
        self.onCopy = onCopy
        self.onRunAgain = onRunAgain
        let span = program.calendar?.interval ?? DateInterval(start: .now, duration: 0)
        _workouts = Query(WorkoutQuery.completed(in: span))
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
                if !isActive {
                    finishedSection
                }
                if let plan, !startsLater {
                    WeekProgress(plan: plan, current: currentWeek, selected: $week)
                }
                if let change {
                    WaitingChange(proposal: change) { onRoute(.review(proposalID: change.id)) }
                }
                if let plan, let calendar {
                    weekDays(plan, calendar: calendar)
                }
                if let plan { about(plan) }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isActive {
                Button("Edit") { editing = true }
            }
            Menu("More", glyph: "ellipsis") {
                if isActive {
                    Button("Ask your AI to change it", glyph: "sparkles") {
                        asking = .program(programID: program.id)
                    }
                }
                Button("Copy into a new program", glyph: "doc.on.doc") { onCopy(program) }
                Button("Delete program", glyph: "trash", role: .destructive) { confirmingDelete = true }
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
            if isActive, running.isEmpty, let next = nextDay {
                PrimaryButton("Start \(next.name)", systemImage: "play.fill", detail: nil) {
                    onRoute(.startDay(next))
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            } else if !isActive {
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
        .onChange(of: pickedStart) {
            guard let pickedStart else { return }
            ProgramBook(context: context).start(program, on: pickedStart)
            week = program.calendar?.currentWeek() ?? 1
        }
        .navigationDestination(isPresented: $showingVersions) {
            ProgramHistoryScreen(program: program, entries: changes)
        }
        .onAppear {
            week = calendar?.currentWeek() ?? 1
            if !isActive { run = ProgramRun.of(program, in: context) }
        }
    }

    var isActive: Bool { program.status == .active }

    /// In use but before its first day: one start card in place of the week bar's card.
    var startsLater: Bool { isActive && program.calendar?.hasStarted() == false }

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

    /// Today's day if it is still to do, else the next one this week.
    private var nextDay: ProgramDay? {
        guard let plan = program.current?.plan, let calendar = program.calendar else { return nil }
        let today = LocalDate.string(for: .now)
        let doneToday = workouts.first?.localDate == today
        let day = ProgramCalendar.day(for: .now, in: plan.days, calendar: calendar)
        guard doneToday, day?.weekday == calendar.weekday(of: .now) else { return day }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
        return ProgramCalendar.day(for: tomorrow, in: plan.days, calendar: calendar)
    }
}
