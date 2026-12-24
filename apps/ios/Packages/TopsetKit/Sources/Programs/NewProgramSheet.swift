import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// New program: answer two questions and get a ready-made one, build
/// it yourself in three steps (basics, your week, review), copy one you've had
/// into the same steps, or ask your AI. Nothing is saved until the last step.
struct NewProgramSheet: View {
    /// The builder's steps after Basics.
    enum Step: Hashable {
        /// Find my program's second question, when Topset doesn't know the days.
        case whereAndHowOften(ReadyPrograms.Want)
        /// The ready-made program the answers lead to, one of its days, and the rest of the library.
        case ready
        case readyDay(String)
        case readyAdjust
        case readyLibrary
        /// The builder's length, deload and progression, from the row on its first page.
        case lengthAndWeights
        case week
        case day(String)
        case review
    }

    let start: ProgramStart
    /// The program to copy, when Copy came from that program; else the sheet asks which.
    var source: Program?
    /// From your last 4 weeks: the program Programs made from History as it opened.
    var historyPlan: ProgramSpec?
    /// Ask your AI with nothing connected: close and open Connect your AI.
    var onConnect: () -> Void = {}

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var draft: PlanDraft?
    @State private var path: [Step] = []
    @State private var copiedFrom: CopySource?
    @State private var finder = ProgramFinder()

    var body: some View {
        // Read here, not only in the pages' closure: SwiftUI keeps that closure, and would push a page
        // for a draft it still thinks is missing.
        let draft = self.draft
        NavigationStack(path: $path) {
            Group {
                switch start {
                case .ask:
                    AskAIScreen(athlete: athletes.first, onConnect: onConnect)
                case .forMe:
                    WantScreen(onPick: answer)
                case .fromHistory:
                    builtForYou
                case .build:
                    if let draft {
                        BasicsForm(draft: draft) { path.append(.week) }
                    }
                case .copy:
                    if let draft, let copiedFrom {
                        BasicsForm(draft: draft, copiedFrom: copiedFrom) { path.append(.week) }
                    } else {
                        CopyPickScreen { copy($0) }
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .navigationDestination(for: Step.self) { destination($0, draft: draft) }
        }
        .onAppear(perform: begin)
        .interactiveDismissDisabled(start != .ask)
    }

    @ViewBuilder
    private func destination(_ step: Step, draft: PlanDraft?) -> some View {
        if case .whereAndHowOften(let want) = step {
            WhereAndHowOftenScreen(want: want, place: TrainingPlace(athletes.first)) { count, place in
                if let athlete = athletes.first { place.save(for: athlete, in: Profile(context: context)) }
                find(want, days: count)
            }
        } else if let draft {
            switch step {
            case .whereAndHowOften: EmptyView()
            case .ready: readyScreen(draft)
            case .readyDay(let key):
                if let input = finder.input { ReadyDayScreen(draft: draft, dayKey: key, input: input) }
            case .readyAdjust: ReadyAdjustScreen(block: Binding(get: { finder.block }, set: adjust))
            case .readyLibrary: ReadyLibraryScreen(shownID: finder.ready?.program.id ?? "", onPick: change)
            case .lengthAndWeights: LengthAndWeightsScreen(draft: draft)
            case .week:
                WeekPlanScreen(draft: draft, onDay: { path.append(.day($0)) }, onNext: { path.append(.review) })
            case .day(let key):
                DayEditorScreen(draft: draft, dayKey: key, onRoute: nil)
            case .review:
                BuildReviewScreen(
                    draft: draft, label: String(localized: "Step 3 of 3 · Review"), choosesSchedule: start == .forMe,
                    onSave: save)
            }
        }
    }

    @ViewBuilder
    private func readyScreen(_ draft: PlanDraft) -> some View {
        if let ready = finder.ready, let input = finder.input {
            ReadyProgramScreen(
                ready: ready, draft: draft, input: input, after: finder.after,
                onDay: { path.append(.readyDay($0)) }, onAdjust: { path.append(.readyAdjust) },
                onOthers: { path.append(.readyLibrary) }, onStart: save
            )
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { path.append(.week) }
                }
            }
        }
    }

    /// From your last 4 weeks: the program Topset made, to review, with Edit to change it first.
    @ViewBuilder private var builtForYou: some View {
        if let draft {
            BuildReviewScreen(
                draft: draft,
                label: String(localized: "From your last 4 weeks · Review"),
                choosesSchedule: true, onSave: save
            )
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { path.append(.week) }
                }
            }
        }
    }

    private func save(_ startOn: Date) {
        guard let draft else { return }
        draft.nameIfBlank()
        ProgramBook(context: context).start(draft.plan, startOn: startOn)
        dismiss()
    }

    private func begin() {
        guard draft == nil else { return }
        switch start {
        case .ask, .forMe: return
        case .fromHistory:
            guard let plan = historyPlan else { return }
            draft = newDraft(plan)
            Diagnostics.note("program made from history", area: "programs", ["days": .int(plan.days.count)])
        case .copy:
            if let source { copy(source) }
        case .build:
            let athlete = athletes.first
            let blank = PlanDraft.blank(
                goal: athlete?.goal ?? .general, experience: athlete?.experience ?? .intermediate,
                startingLoad: startingLoad)
            // Start from the lifter's own week and rule, when setup or Settings has them.
            if let days = athlete?.trainingDays, !days.isEmpty { blank.setWeekdays(days) }
            if let preferences = athlete?.preferences { blank.plan.progression = preferences.planProgression }
            draft = blank
        }
    }

    private func copy(_ program: Program) {
        draft = PlanDraft.copy(
            of: program, experience: athletes.first?.experience ?? .intermediate, startingLoad: startingLoad)
        copiedFrom = draft == nil ? nil : CopySource(program)
    }

    private var startingLoad: (String) -> Double? {
        { [context] id in ExerciseStatsQuery.stats(for: id, in: context)?.nextLoadLb }
    }
}

/// Find my program: from an answer to its page.
extension NewProgramSheet {
    /// The first question answered. The second waits only when the lifter's
    /// days aren't known and the program doesn't set them.
    private func answer(_ want: ReadyPrograms.Want) {
        if finder.needsDays(want, athlete: athletes.first) {
            path.append(.whereAndHowOften(want))
        } else {
            find(want)
        }
    }

    private func find(_ want: ReadyPrograms.Want, days: Int? = nil) {
        Task {
            guard await finder.find(want, days: days, athlete: athletes.first) else { return }
            draftReady()
            path.append(.ready)
        }
    }

    /// Another program picked from the library takes this one's place.
    private func change(to program: ReadyPrograms.Program) {
        Task {
            guard await finder.change(to: program, athlete: athletes.first) else { return }
            draftReady()
            // Back may have been tapped while it was fitted.
            if path.last == .readyLibrary { path.removeLast() }
        }
    }

    /// Muscles to bring up fit the program again; a new length only moves the deload.
    private func adjust(_ block: BlockChoices) {
        draft?.plan.weeks = block.weeks
        draft?.plan.deload = PlanDeload(weeks: [block.weeks])
        Task.immediate {
            guard await finder.adjust(block), finder.ready?.plan.focus != draft?.plan.focus else { return }
            draftReady()
        }
    }

    private func draftReady() {
        guard let plan = finder.ready?.plan else { return }
        draft = newDraft(plan)
        Diagnostics.note("ready-made program shown", area: "programs", ["days": .int(plan.days.count)])
    }

    private func newDraft(_ plan: ProgramSpec) -> PlanDraft {
        PlanDraft(
            plan: plan, original: nil, experience: athletes.first?.experience ?? .intermediate,
            startingLoad: startingLoad)
    }
}
