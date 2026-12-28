import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// How a week went, on one page: what got better, where the goals stand and
/// the one thing for next week. A program's last week shows what the goals
/// came to and asks what's next. With no program it is a calendar week. Built on the phone.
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
    @Environment(\.skyTime) private var skyTime
    @Query(ProgramQuery.all()) private var programs: [Program]
    /// The week as it was opened, then again after each change made here.
    @State var review: WeeklyCheckIn
    @State private var showingGoals = false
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
    @State private var keepsGoing = true
    @State private var off: Set<String> = []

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
        self.onNew = onNew
        self.onClose = onClose
        self.onConnect = onConnect
        self.onWeight = onWeight
    }

    /// The week's program; nil with none.
    var program: Program? { programs.first { $0.id == review.programID } }

    /// The lifter can still change what comes after this week.
    var canChange: Bool { review.isLatest && program?.isInUse == true }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s6) {
                    scene
                    if let next = review.nextBlock {
                        if !review.results.isEmpty { TitledSection(resultsTitle) { ProgramResults(review.results) } }
                        newMaxes
                        TitledSection("What’s next?") {
                            WhatsNextChoice(next: next, keepsGoing: $keepsGoing, off: $off)
                        }
                    } else {
                        if !review.gains.isEmpty { TitledSection("Got better") { WeekGains(review.gains) } }
                        if let words = WeekGoalWords(review) { goalsRow(words) }
                        if canChange || !review.hasProgram { nextWeek }
                    }
                    WeekReminderOffer(permissions: permissions)
                }
                .padding(.horizontal, Space.s4)
                .padding(.top, Space.s2)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: WeekText.span(review)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { onClose() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                dock.padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
            }
            .navigationDestination(isPresented: $showingGoals) {
                if let program { GoalsScreen(program: program) }
            }
        }
        .cue(.selection, trigger: off)
        .cue(.selection, trigger: keepsGoing)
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
            // Read once it is open: its row on Today has done its job.
            book.markRead(review)
        }
        .task { await loadGoals() }
    }

    private var scene: some View {
        LiftSceneHeader(
            WeekText.lift(review), eyebrow: WeekText.workouts(review), title: WeekText.headline(review),
            light: TrailLight(at: skyTime ?? .now)
        )
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    /// Goals, once one of the lifts has one.
    private var resultsTitle: LocalizedStringKey {
        review.results.contains { $0.goal != nil } ? "Goals" : "Your lifts"
    }

    private func goalsRow(_ words: WeekGoalWords) -> some View {
        TitledSection("Goals") {
            PageRow("\(words.title)", systemImage: "flag", detail: words.detail) { showingGoals = true }
                .cardSurface()
                .disabled(program == nil)
        }
    }

    @ViewBuilder private var dock: some View {
        if let next = review.nextBlock {
            if keepsGoing {
                PrimaryButton(WhatsNextChoice.button(next), detail: nil) {
                    ProgramBook(context: context).answer(next, off: off)
                    onClose()
                }
            } else {
                VStack(spacing: Space.s2) {
                    PrimaryButton("Find my program") { onNew(.forMe) }
                    SecondaryButton("Build it yourself") { onNew(.build) }
                }
            }
        } else {
            PrimaryButton("Done", action: onClose)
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
