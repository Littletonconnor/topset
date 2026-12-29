import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// A set harder than planned eases the sets still to come, and a light
    /// one makes them heavier while the lift finds its weight; a toast says
    /// where to and why, with Undo. On a lift Topset knows, a first working
    /// set that met its plan but felt heavier than usual offers a lighter day
    /// instead: a choice, so it waits on the lift's page, not in a toast.
    /// Today's reading follows either way: a top set sets its back-offs,
    /// and two light first lifts start the later lifts of the same muscles
    /// lighter, each in a toast with Undo.
    func adjustLoads(after set: WorkoutSet, with log: WorkoutLog) {
        guard let id = set.exercise?.exerciseID else { return }
        let learning = calibrating[id] != nil
        let change = log.adjustLoads(after: set, learning: learning)
        if change == nil, !learning, let day = log.lighterDay(after: set) {
            Motion.animate(.layout) { lighterDay = day }
        }
        let today = log.todayLoads(after: set)
        offerHeavier(after: set, with: log)
        guard let shown = change ?? today else { return }
        // Both can move at once, a set and the lifts after it: one toast, and its Undo puts back both.
        let moved = [change, today].compactMap { $0 }
        toast = Self.toast(for: shown, effort: effort) { [context] in
            for each in moved { WorkoutLog(context: context).undo(each) }
        }
    }

    /// "Working sets now 185 lb", "Aim for 8 reps next" or "3 lifts start
    /// lighter", over the first sentence of why in the lifter's effort scale.
    static func toast(for change: LoadChange, effort: EffortScale, undo: @escaping () -> Void) -> ToastMessage {
        let title =
            if change.lifts > 1 {
                String(localized: "\(change.lifts) lifts start lighter")
            } else if let reps = change.reps {
                String(localized: "Aim for \(reps) reps next")
            } else {
                String(localized: "Working sets now \(loadLabel(change.loadLb))")
            }
        return .topset(title, because: effort.reworded(firstSentence(of: change.because)), undo: undo)
    }

    /// "Last warm-up had 3 left. Starting at 205." → "Last warm-up had 3 left."
    static func firstSentence(of text: String) -> String {
        guard let end = text.range(of: ". ") else { return text }
        return String(text[..<end.lowerBound]) + "."
    }

    /// The lighter day on its lift's page or its superset's, until it's taken or the next set is logged.
    @ViewBuilder
    func lighterDayNotice(for lifts: [WorkoutExercise]) -> some View {
        if let day = lighterDay, day.isOpen, lifts.contains(where: { $0.id == day.exercise.id }) {
            Notice(
                .attention, systemImage: "scalemass",
                title: Text(verbatim: Self.firstSentence(of: day.because).trimmingCharacters(in: ["."])),
                detail: Text(verbatim: Self.lighterLine(day.loadLb, of: lifts.count > 1 ? day.exercise.name : nil))
            ) {
                Button("Go lighter") { takeLighterDay(day) }.buttonStyle(.pillProminent)
            }
            .motionTransition(.fade)
        }
    }

    /// "A lighter day: 175 lb"; on a superset's page it names the lift.
    static func lighterLine(_ loadLb: Double, of lift: String?) -> String {
        lift.map { String(localized: "A lighter day for \($0): \(loadLabel(loadLb))") }
            ?? String(localized: "A lighter day: \(loadLabel(loadLb))")
    }

    private func takeLighterDay(_ day: LighterDay) {
        Motion.animate(.layout) { lighterDay = nil }
        guard let change = log.take(day) else { return }
        toast = Self.toast(for: change, effort: effort) { [context] in WorkoutLog(context: context).undo(change) }
    }

    /// A set well past its reps offers heavier ones for the rest of its lift, in
    /// the next set's card. Read again when the set is changed or the workout reopened.
    func offerHeavier(after set: WorkoutSet, with log: WorkoutLog) {
        guard let exercise = set.exercise, !isAttempt(set) else { return }
        // One question at a time: a lighter day just offered on the lift stands.
        let isAskingLighter = lighterDay.map { $0.isOpen && $0.exercise.id == exercise.id } ?? false
        heavier[exercise.id] =
            isAskingLighter ? nil : log.heavierSets(after: set, learning: calibrating[exercise.exerciseID] != nil)
    }

    /// The offers still open when the workout comes back on screen.
    func readHeavier() {
        for exercise in workout.exercises {
            guard let last = exercise.orderedSets.last(where: { $0.isLogged && $0.type.isWork }) else { continue }
            offerHeavier(after: last, with: log)
        }
    }

    /// The offer under the lift's next set, while it stands.
    func heavierRow(for set: WorkoutSet) -> HeavierRow? {
        guard let id = set.exercise?.id, let offer = heavier[id], offer.sets > 0 else { return nil }
        return HeavierRow(extra: offer.extra, sets: offer.sets, loadLb: offer.loadLb) { takeHeavier(offer, on: id) }
    }

    private func takeHeavier(_ offer: HeavierSets, on id: WorkoutExercise.ID) {
        let sets = offer.sets
        guard let change = Motion.animate(.layout, { log.take(offer) }) else { return }
        heavier[id] = nil
        let title =
            sets == 1
            ? String(localized: "Last set now \(loadLabel(change.loadLb))")
            : String(localized: "\(sets) sets now \(loadLabel(change.loadLb))")
        toast = .undo(title) { [context] in WorkoutLog(context: context).undo(change) }
    }

    /// Deletes at once, with Undo: deleting a set is common and easy to put back.
    func deleteSet(_ set: WorkoutSet) {
        let text = String(localized: "\(WorkoutProgress.title(ofLabel: label(of: set))) deleted")
        guard let deleted = Motion.animate(.layout, { log.delete(set) }) else { return }
        toast = .undo(text) { [log] in Motion.animate(.layout) { log.restore(deleted) } }
    }
}
