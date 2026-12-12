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
/// next planned day.
struct ProgramScreen: View {
    let program: Program
    let onRoute: (ProgramsRoute) -> Void
    /// Leaves this screen, then deletes the program.
    let onDelete: (Program) -> Void

    @Environment(\.modelContext) private var context

    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    /// Only this program's weeks, so the screen's cost doesn't grow with history.
    @Query var workouts: [Workout]
    @State var week = 1
    @State var openDay: ProgramDay?
    @State private var editing = false
    @State private var confirmingDelete = false
    @State private var asking: AskTopic?
    @State private var connectAfterAsk = false

    init(program: Program, onRoute: @escaping (ProgramsRoute) -> Void, onDelete: @escaping (Program) -> Void) {
        self.program = program
        self.onRoute = onRoute
        self.onDelete = onDelete
        let span = program.calendar?.interval ?? DateInterval(start: .now, duration: 0)
        _workouts = Query(WorkoutQuery.completed(in: span))
    }

    var body: some View {
        let plan = program.current?.plan
        let calendar = program.calendar
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                header
                if let plan {
                    WeekProgress(plan: plan, current: currentWeek, selected: $week, starts: startsText)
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
            Menu("More", systemImage: "ellipsis") {
                if isActive {
                    Button("Ask your AI to change it", systemImage: "sparkles") {
                        asking = .program(programID: program.id)
                    }
                }
                if !isActive || calendar?.hasStarted() != true {
                    Button("Start this week", systemImage: "play") {
                        ProgramBook(context: context).startThisWeek(program)
                        week = program.calendar?.currentWeek() ?? 1
                    }
                }
                Button("Delete program", systemImage: "trash", role: .destructive) { confirmingDelete = true }
            }
        }
        .confirmationDialog(
            Text(verbatim: "Delete \(program.name)?"), isPresented: $confirmingDelete, titleVisibility: .visible
        ) {
            Button("Delete program", role: .destructive) { onDelete(program) }
        } message: {
            Text("Its versions go too. Workouts you logged on it stay in History.")
        }
        .safeAreaBar(edge: .bottom) {
            if isActive, let next = nextDay {
                PrimaryButton("Start \(next.name)", systemImage: "play.fill", detail: nil) {
                    onRoute(.startDay(next))
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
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
        .onAppear { week = calendar?.currentWeek() ?? 1 }
    }

    var isActive: Bool { program.status == .active }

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
