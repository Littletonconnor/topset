import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// New program: build it yourself in three steps (basics, your week, review),
/// or ask your AI. Nothing is saved until the last step.
struct NewProgramSheet: View {
    /// The builder's steps after Basics.
    enum Step: Hashable {
        case week
        case day(String)
        case review
    }

    let start: ProgramStart
    /// Ask your AI with nothing connected: close and open Connect your AI.
    var onConnect: () -> Void = {}

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var draft: PlanDraft?
    @State private var path: [Step] = []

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
        .onAppear {
            guard draft == nil else { return }
            let athlete = athletes.first
            let blank = PlanDraft.blank(
                goal: athlete?.goal ?? .general,
                experience: athlete?.experience ?? .intermediate,
                startingLoad: { [context] id in ExerciseStatsQuery.stats(for: id, in: context)?.nextLoadLb }
            )
            // Start from the lifter's own week and rule, when setup or Settings has them.
            if let days = athlete?.trainingDays, !days.isEmpty { blank.setWeekdays(days) }
            if let preferences = athlete?.preferences { blank.plan.progression = preferences.planProgression }
            draft = blank
        }
        .interactiveDismissDisabled(start == .build)
    }
}
