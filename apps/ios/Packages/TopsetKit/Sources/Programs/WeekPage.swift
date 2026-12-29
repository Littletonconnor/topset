import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// How a week went, on a few full-screen pages: what got better, where the goals stand and
/// the one thing for next week. A program's last week opens on what the goals
/// came to and ends on what's next. With no program it is a calendar week. Built on the phone.
public struct WeekPage: View {
    /// Finds a new program, or opens the builder.
    let onNew: (ProgramStart) -> Void
    let onClose: () -> Void
    /// Opens Connect your AI, once this has closed.
    let onConnect: () -> Void
    /// Opens the weight goal's page.
    let onWeight: () -> Void

    @Environment(\.modelContext) var context
    @Environment(\.systemPermissions) var permissions
    @Query(ProgramQuery.all()) private var programs: [Program]
    /// The week as it was opened, then again after each change made here.
    @State var review: WeeklyCheckIn
    @State var step: WeekStep
    @State var showingGoals = false
    /// Each main lift's goal as the goal sheet offers it.
    @State var goals: ProgramGoals?
    @State var editing: ProgramGoal?
    /// The set the goal sheet opens on, from the suggestion.
    @State var suggested: GoalSet?
    /// The coach's answer, open on its own page.
    @State var coaching: WeeklyCheckIn?
    @State private var connectAfterCoach = false
    /// The coach's fix the lifter took after this week.
    @State var fixTaken: CoachMemory.Taken?
    /// The fix is being taken, while iOS is asked about its reminder.
    @State var isTaking = false
    /// What stood in the way of the fix.
    @State var fixTrouble: FixTrouble?
    /// The page behind the week's question, open over this one.
    @State var look: ChangeLook?
    /// Kept until that page has gone, to see what was done there.
    @State var looked: ChangeLook?
    /// The last change made here, with the change-log line that undoes it.
    @State var done: Done?
    /// What's next in the program's last week: running it again, less the changes switched off, or another.
    @State var keepsGoing = true
    @State var off: Set<String> = []
    /// The days the coach's fix adds sets to, worked out once.
    @State var moreSets: [GroundFigures.Figure] = []

    /// A change made here: what it did, and how to undo it.
    struct Done {
        var text: String
        var entry: ChangeEntry?
        /// The week's question it said yes to, which Undo asks again.
        var taken: WeekChange.Taken?
    }

    /// The page behind the week's question, and the program's version as it opened.
    struct ChangeLook: Identifiable {
        let change: WeekChange
        let version: Int?
        var id: WeekChange { change }
    }

    enum FixTrouble {
        case muted, outdated
    }

    public init(
        review: WeeklyCheckIn, onNew: @escaping (ProgramStart) -> Void, onClose: @escaping () -> Void,
        onConnect: @escaping () -> Void, onWeight: @escaping () -> Void
    ) {
        _review = State(initialValue: review)
        _step = State(initialValue: review.asksWhatsNext ? .results : .week)
        self.onNew = onNew
        self.onClose = onClose
        self.onConnect = onConnect
        self.onWeight = onWeight
    }

    /// The week's program; nil with none.
    var program: Program? { programs.first { $0.id == review.programID } }

    /// The lifter can still change what comes after this week.
    var canChange: Bool { review.isLatest && program?.isInUse == true }

    /// The pages, in order. New maxes keep theirs once answered, to say what changed.
    var steps: [WeekStep] {
        WeekStep.list(
            review, canChange: canChange || !review.hasProgram,
            asksMaxes: review.change != nil || done != nil || fixTrouble != nil)
    }

    public var body: some View {
        SkyTour(steps, at: $step, light: \.light, onClose: onClose) { step, place in
            page(step, in: place)
        } dock: { step in
            dock(step)
        }
        .cue(.selection, trigger: off)
        .cue(.selection, trigger: keepsGoing)
        .sheet(isPresented: $showingGoals, onDismiss: { Task { await reload() } }) { goalsPage }
        .sheet(item: $editing, onDismiss: { suggested = nil }) { goal in
            GoalSheet(goal: goal, by: goals?.by, suggested: suggested) { set in save(set, for: goal) }
        }
        .sheet(item: $coaching, onDismiss: coachClosed) { week in
            CoachScreen(review: week, onClose: { _ in coaching = nil }) {
                connectAfterCoach = true
                coaching = nil
            }
        }
        .sheet(item: $look, onDismiss: { if let looked { closed(looked) } }) { page(for: $0) }
        .onAppear {
            let book = ProgramBook(context: context)
            if let next = review.nextBlock { off = book.answer(to: next) ?? [] }
            fixTaken = book.fixTaken(programID: review.programID, week: review.week)
            moreSets = review.advice.map { NextStep.days($0, in: program?.current?.plan) } ?? []
            // Read once it is open: its row on Today has done its job.
            book.markRead(review)
        }
        .task { await loadGoals() }
    }

    /// The goals on their own page, to change one.
    @ViewBuilder private var goalsPage: some View {
        if let program {
            NavigationStack {
                GoalsScreen(program: program)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) { showingGoals = false }
                        }
                    }
            }
        }
    }

    /// The coach's page closed: the week shows what was answered at once.
    private func coachClosed() {
        guard !connectAfterCoach else {
            connectAfterCoach = false
            onConnect()
            return
        }
        Task { await reload() }
    }
}
