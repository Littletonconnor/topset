import History
import Logging
import Programs
import Proposals
import Store
import SwiftUI

/// What the live workout opens from other features: Ask your AI about today
/// or a lift, a lift's plan from now on, your AI's change to today, and a
/// lift's whole history.
extension AppTabs {
    var workoutLinks: WorkoutLinks {
        WorkoutLinks { link, onSaved in
            switch link {
            case .ask(let plan, let exerciseID):
                AnyView(
                    AskAISheet(topic: .workout(plan, exerciseID: exerciseID)) {
                        connectAfterWorkout = true
                        minimizeWorkout()
                    })
            case .askSession(let date):
                AnyView(
                    AskAISheet(topic: .session(date: date)) {
                        connectAfterWorkout = true
                        minimizeWorkout()
                    })
            case .editFromNowOn(let plan, let slotKey):
                AnyView(FromNowOnSheet(plan: plan, slotKey: slotKey, onSaved: onSaved))
            case .review(let proposalID):
                AnyView(ProposalReviewScreen(proposalID: proposalID) { _ in })
            case .exerciseHistory(let exerciseID):
                AnyView(ExerciseScreen(exerciseID: exerciseID))
            }
        }
    }

    /// Connect your AI, once the workout has closed after Ask your AI found none.
    func openConnectAfterWorkout() {
        guard connectAfterWorkout else { return }
        connectAfterWorkout = false
        sheet = .connectAI
    }

    /// Do this again from History: a new workout with the past one's lifts,
    /// or the running workout when one is already going.
    func startAgain(_ past: Workout) {
        let log = WorkoutLog(context: context)
        workout = log.again(past, for: athlete) ?? log.activeWorkout()
    }
}
