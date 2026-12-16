import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// New program: have Topset build it from your answers and review it, build
/// it yourself in three steps (basics, your week, review), copy one you've had
/// into the same steps, or ask your AI. Nothing is saved until the last step.
struct NewProgramSheet: View {
    /// The builder's steps after Basics.
    enum Step: Hashable {
        /// Build it for me, after Your block: the program Topset made.
        case built
        case week
        case day(String)
        case review
    }

    let start: ProgramStart
    /// The program to copy, when Copy came from that program; else the sheet asks which.
    var source: Program?
    /// Ask your AI with nothing connected: close and open Connect your AI.
    var onConnect: () -> Void = {}

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var draft: PlanDraft?
    @State private var path: [Step] = []
    @State private var copiedFrom: CopySource?
    /// Build it for me's Your block answers, filled in from the profile.
    @State private var block: BlockChoices?

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                switch start {
                case .ask:
                    AskAIScreen(athlete: athletes.first, onConnect: onConnect)
                case .forMe:
                    BlockFormScreen(block: blockChoices, experience: experience, onBuild: buildForMe)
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
            .navigationDestination(for: Step.self) { step in
                if let draft {
                    switch step {
                    case .built:
                        builtForYou
                    case .week:
                        WeekPlanScreen(draft: draft, onDay: { path.append(.day($0)) }) { path.append(.review) }
                    case .day(let key):
                        DayEditorScreen(draft: draft, dayKey: key, onRoute: nil)
                    case .review:
                        BuildReviewScreen(draft: draft, onSave: save)
                    }
                }
            }
        }
        .onAppear(perform: begin)
        .interactiveDismissDisabled(start != .ask)
    }

    /// Your block's answers, filled in from the profile until the lifter changes one.
    private var blockChoices: Binding<BlockChoices> {
        Binding(get: { block ?? BlockChoices(athlete: athletes.first) }, set: { block = $0 })
    }

    private var experience: Experience { athletes.first?.experience ?? .intermediate }

    /// Topset builds the block from Your block, off the main actor, and opens it for review.
    private func buildForMe() {
        let athlete = athletes.first
        let choices = block ?? BlockChoices(athlete: athlete)
        let input = ProgramBuilder.Input(athlete: athlete, block: choices, familiar: [])
        let experience = athlete?.experience ?? .intermediate
        let container = context.container
        Task {
            guard
                let plan = await ProgramBuilder.plan(
                    in: container, input: input, keepLifts: choices.exercises == .keep),
                path.isEmpty
            else { return }
            draft = PlanDraft(plan: plan, original: nil, experience: experience, startingLoad: startingLoad)
            Diagnostics.note(
                "program built for lifter", area: "programs",
                ["days": .int(plan.days.count), "focus": .int(choices.focus.count), "weeks": .int(plan.weeks)])
            path = [.built]
        }
    }

    /// Build it for me: the program Topset made, to review, with Edit to change it first.
    @ViewBuilder private var builtForYou: some View {
        if let draft {
            BuildReviewScreen(
                draft: draft,
                label: start == .fromHistory
                    ? String(localized: "From your last 4 weeks · Review")
                    : String(localized: "Built for you · Review"),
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
        ProgramBook(context: context).start(draft.plan, startOn: startOn)
        dismiss()
    }

    private func begin() {
        guard draft == nil else { return }
        switch start {
        case .ask: return
        case .forMe: return
        case .fromHistory:
            Task { await beginFromHistory() }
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

    /// From your last 4 weeks: built off the main actor, then shown for review.
    private func beginFromHistory() async {
        let athlete = athletes.first
        let experience = athlete?.experience ?? .intermediate
        let rest = (athlete?.preferences?.restCompoundSeconds ?? 150, athlete?.preferences?.restAccessorySeconds ?? 90)
        guard
            let plan = await ProgramFromHistory.plan(
                in: context.container, goal: athlete?.goal ?? .general, experience: experience, rest: rest),
            draft == nil
        else { return }
        draft = PlanDraft(plan: plan, original: nil, experience: experience, startingLoad: startingLoad)
        Diagnostics.note("program made from history", area: "programs", ["days": .int(plan.days.count)])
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
