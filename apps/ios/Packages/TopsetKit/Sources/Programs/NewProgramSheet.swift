import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// New program: build it yourself in three steps (basics, your week, review),
/// copy one you've had into the same steps, or ask your AI. Nothing is saved
/// until the last step.
struct NewProgramSheet: View {
    /// The builder's steps after Basics.
    enum Step: Hashable {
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

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                switch start {
                case .ask:
                    AskAIScreen(athlete: athletes.first, onConnect: onConnect)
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
                    Button("Cancel") { dismiss() }
                }
            }
            .navigationDestination(for: Step.self) { step in
                if let draft {
                    switch step {
                    case .week:
                        WeekPlanScreen(draft: draft, onDay: { path.append(.day($0)) }) { path.append(.review) }
                    case .day(let key):
                        DayEditorScreen(draft: draft, dayKey: key, onRoute: nil)
                    case .review:
                        BuildReviewScreen(draft: draft) { startOn in
                            ProgramBook(context: context).start(draft.plan, startOn: startOn)
                            dismiss()
                        }
                    }
                }
            }
        }
        .onAppear(perform: begin)
        .interactiveDismissDisabled(start != .ask)
    }

    private func begin() {
        guard draft == nil else { return }
        switch start {
        case .ask: return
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
