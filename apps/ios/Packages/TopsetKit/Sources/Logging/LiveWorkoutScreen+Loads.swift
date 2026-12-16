import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// While a lift finds its weight, a rated set moves the sets still to
    /// come, and a toast says where to and why, with Undo. On a lift Topset
    /// knows, a heavy first working set offers a lighter day instead: a
    /// choice, so it waits on the lift's page rather than in a toast.
    /// Today's reading follows either way: a top set sets its back-offs,
    /// and two light first lifts start the later lifts of the same muscles
    /// lighter, each in a toast with Undo.
    func adjustLoads(after set: WorkoutSet) {
        guard let id = set.exercise?.exerciseID else { return }
        var change: LoadChange?
        if calibrating[id] != nil {
            change = log.adjustLoads(after: set)
        } else if let day = log.lighterDay(after: set) {
            Motion.animate(.layout) { lighterDay = day }
        }
        let today = log.todayLoads(after: set)
        guard let shown = change ?? today else { return }
        toast = Self.toast(for: shown) { [context] in WorkoutLog(context: context).undo(shown) }
    }

    /// "Working sets now 185 lb", or "3 lifts start lighter", over the first sentence of why.
    static func toast(for change: LoadChange, undo: @escaping () -> Void) -> ToastMessage {
        let title =
            change.lifts > 1
            ? String(localized: "\(change.lifts) lifts start lighter")
            : String(localized: "Working sets now \(loadLabel(change.loadLb))")
        return .topset(title, because: firstSentence(of: change.because), undo: undo)
    }

    /// "Last warm-up had 3 left. Starting at 205." → "Last warm-up had 3 left."
    static func firstSentence(of text: String) -> String {
        guard let end = text.range(of: ". ") else { return text }
        return String(text[..<end.lowerBound]) + "."
    }

    /// The lighter day on its lift's page, until it's taken or the next set is logged.
    @ViewBuilder
    func lighterDayNotice(for exercise: WorkoutExercise) -> some View {
        if let day = lighterDay, day.exercise.id == exercise.id, day.isOpen {
            Notice(
                .attention, systemImage: "scalemass",
                title: Text(verbatim: Self.firstSentence(of: day.because).trimmingCharacters(in: ["."])),
                detail: Text("A lighter day: \(loadLabel(day.loadLb))")
            ) {
                Button("Go lighter") { takeLighterDay(day) }.buttonStyle(.pillProminent)
            }
            .motionTransition(.fade)
        }
    }

    private func takeLighterDay(_ day: LighterDay) {
        Motion.animate(.layout) { lighterDay = nil }
        guard let change = log.take(day) else { return }
        toast = Self.toast(for: change) { [context] in WorkoutLog(context: context).undo(change) }
    }

    /// Deletes at once, with Undo: deleting a set is common and easy to put back.
    func deleteSet(_ set: WorkoutSet) {
        let text =
            set.type == .warmup
            ? String(localized: "Warm-up deleted") : String(localized: "Set \(label(of: set)) deleted")
        guard let deleted = Motion.animate(.layout, { log.delete(set) }) else { return }
        toast = .undo(text) { [log] in Motion.animate(.layout) { log.restore(deleted) } }
    }
}
