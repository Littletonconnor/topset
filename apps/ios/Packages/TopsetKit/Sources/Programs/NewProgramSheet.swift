import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// New program: answer a few questions and get a ready-made one, build
/// it yourself in three steps (basics, your week, review), copy one you've had
/// into the same steps, or ask your AI. It starts at the last step; closed before
/// that, it is kept for later (`KeptPlan`).
struct NewProgramSheet: View {
    /// The builder's steps after Basics.
    enum Step: Hashable {
        /// How long they have lifted, the first time a program is found for them.
        case experience(Asked)
        /// Find my program's next question, when Topset doesn't know the days.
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

    /// What was tapped before the question about experience, to go on with once it's answered.
    enum Asked: Hashable {
        case want(ReadyPrograms.Want)
        /// A ready-made program on a shelf, by id.
        case program(String)
    }

    let start: ProgramStart
    /// The program to copy, when Copy came from that program; else the sheet asks which.
    var source: Program?
    /// From your last 4 weeks: the program Programs made from History as it opened.
    var historyPlan: ProgramSpec?
    /// A program closed before it was finished, to go on with.
    var kept: KeptPlan?
    /// Ask your AI with nothing connected: close and open Connect your AI.
    var onConnect: () -> Void = {}

    @Environment(\.modelContext) var context
    @Environment(\.dismiss) var dismiss
    @Query(sort: \Athlete.createdAt) var athletes: [Athlete]
    @State var draft: PlanDraft?
    @State var path: [Step] = []
    @State private var copiedFrom: CopySource?
    @State var finder = ProgramFinder()
    /// What a new program is kept under until it is saved.
    @State var newID = "new_\(UUID().uuidString)"
    /// Saved or deleted, so nothing is kept from here on.
    @State var isDone = false
    @State var confirmingClose = false

    var body: some View {
        // Read here, not only in the pages' closure: SwiftUI keeps that closure, and would push a page
        // for a draft it still thinks is missing.
        let draft = self.draft
        NavigationStack(path: $path) {
            Group {
                switch start {
                case .ask:
                    AskAIScreen(athlete: athletes.first, onConnect: onConnect)
                case .coachProgram:
                    AskAIScreen(athlete: athletes.first, topic: .coachProgram, onConnect: onConnect)
                case .forMe:
                    WantScreen(onPick: answer)
                case .readyMade:
                    shelves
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
                    closeButton
                }
            }
            .navigationDestination(for: Step.self) { destination($0, draft: draft) }
        }
        .background {
            if let draft { Color.clear.modifier(KeepsPlan(draft: draft, id: keptID, isOn: !isDone)) }
        }
        .onAppear(perform: begin)
        .interactiveDismissDisabled(start != .ask && start != .coachProgram)
    }

    @ViewBuilder
    private func destination(_ step: Step, draft: PlanDraft?) -> some View {
        if case .experience(let asked) = step {
            ExperienceScreen { answer($0, to: asked) }
        } else if case .whereAndHowOften(let want) = step {
            WhereAndHowOftenScreen(want: want, place: TrainingPlace(athletes.first)) { count, place in
                if let athlete = athletes.first { place.save(for: athlete, in: Profile(context: context)) }
                find(want, days: count)
            }
        } else if let draft {
            switch step {
            case .experience, .whereAndHowOften: EmptyView()
            case .ready: readyScreen(draft)
            case .readyDay(let key):
                if let input = finder.fitted { ReadyDayScreen(draft: draft, dayKey: key, input: input) }
            case .readyAdjust:
                ReadyAdjustScreen(
                    block: Binding(get: { finder.block }, set: adjust), choices: finder.ready?.focusChoices ?? [],
                    program: finder.ready?.program)
            case .readyLibrary: shelves
            case .lengthAndWeights: LengthAndWeightsScreen(draft: draft)
            case .week:
                WeekPlanScreen(draft: draft, onDay: { path.append(.day($0)) }, onNext: { path.append(.review) })
            case .day(let key):
                DayEditorScreen(draft: draft, dayKey: key, onRoute: nil)
            case .review:
                BuildReviewScreen(
                    draft: draft, label: String(localized: "Step 3 of 3 · Review"),
                    choosesSchedule: start == .forMe || start == .readyMade,
                    onSave: save)
            }
        }
    }

    /// From your last 4 weeks: the program Topset made, to review, with Edit to change it first.
    @ViewBuilder private var builtForYou: some View {
        if let draft {
            BuildReviewScreen(
                draft: draft,
                label: String(localized: "Review"),
                choosesSchedule: true, onSave: save
            )
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { path.append(.week) }
                }
            }
        }
    }

    private func begin() {
        guard draft == nil else { return }
        if let kept {
            draft = PlanDraft(
                plan: kept.plan, original: nil, isContinued: true,
                experience: athletes.first?.experience ?? .intermediate,
                startingLoad: startingLoad)
            path = [.week]
            return
        }
        switch start {
        case .ask, .coachProgram, .forMe, .readyMade: return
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
}

extension NewProgramSheet {
    private func copy(_ program: Program) {
        draft = PlanDraft.copy(
            of: program, experience: athletes.first?.experience ?? .intermediate, startingLoad: startingLoad)
        copiedFrom = draft == nil ? nil : CopySource(program)
    }

    var startingLoad: (String) -> Double? {
        { [context] id in ExerciseStatsQuery.stats(for: id, in: context)?.nextLoadLb }
    }
}
