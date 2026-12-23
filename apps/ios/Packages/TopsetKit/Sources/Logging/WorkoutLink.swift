import Foundation
import Store
import SwiftUI
import Training

/// A screen from another feature that the live workout opens over itself:
/// Ask your AI, an exercise's plan from now on, your AI's change to today,
/// a lift's whole history, the share card from the summary, or what a
/// lifter's friends have to do with it. `AppFeature` builds them, so features never depend on each other.
public enum WorkoutLink: Hashable, Identifiable {
    /// Ask your AI about today's session.
    case ask(WorkoutPlan)
    /// Ask your AI for a session, on a workout started without a program day.
    case askSession(date: Date)
    /// Sets, reps, weight and rest for one slot, saved as the next version.
    case editFromNowOn(WorkoutPlan, slotKey: String)
    /// Your AI's change to today, waiting for a decision.
    case review(proposalID: String)
    /// One lift's page: your max, frequency, reps at your weights, every session.
    case exerciseHistory(exerciseID: String)
    /// The share cards for a finished workout: the workout, then its new best.
    case share([ShareMoment])
    /// The running challenges a workout finished on this day counts for, on
    /// Workout complete; draws nothing without one.
    case countsFor(localDate: String)
    /// Who cheered the last workout, over the first set; draws nothing without a cheer.
    case cheers
    /// The bar friends load together, on Workout complete; draws nothing without friends.
    case friendsBar

    public var id: Self { self }
}

/// How `AppFeature` draws each link. `onSaved` hands back the change-log
/// line of a change saved from now on, for the workout's Undo toast.
public struct WorkoutLinks {
    let content: (WorkoutLink, _ onSaved: @escaping (ChangeEntry) -> Void) -> AnyView

    public init(content: @escaping (WorkoutLink, _ onSaved: @escaping (ChangeEntry) -> Void) -> AnyView) {
        self.content = content
    }

    /// Previews and tests: the links open nothing.
    public static let none = WorkoutLinks { _, _ in AnyView(EmptyView()) }
}
