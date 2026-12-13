import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// While a lift finds its weight, a rated set moves the sets still to
    /// come. The toast says why, with Undo. On a lift Topset knows, a heavy
    /// last warm-up offers a lighter day instead.
    func adjustLoads(after set: WorkoutSet, warmupRpe: Double? = nil) {
        guard let id = set.exercise?.exerciseID else { return }
        // A lift Topset knows: a heavy last warm-up offers a lighter day, never forces one.
        guard calibrating.contains(id) else {
            guard let day = log.lighterDay(after: set, warmupRpe: warmupRpe) else { return }
            toast = UndoToast.Message(
                text: day.because,
                redo: { [context] in _ = WorkoutLog(context: context).take(day) },
                actionTitle: String(localized: "Go lighter"))
            return
        }
        guard let change = log.adjustLoads(after: set, warmupRpe: warmupRpe) else { return }
        toast = UndoToast.Message(
            text: change.because,
            redo: { [context] in WorkoutLog(context: context).undo(change) },
            actionTitle: String(localized: "Undo"))
    }
}
