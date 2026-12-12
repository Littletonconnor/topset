import DesignSystem
import Store
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// What each `Sheet` shows.
    @ViewBuilder
    func sheetContent(_ sheet: Sheet) -> some View {
        switch sheet {
        case .edit(let set, let field):
            SetEntrySheet(entryContext(set), field: field) { load, reps, rpe in
                commit(set, loadLb: load, reps: reps, rpe: rpe)
            }
        case .setOptions(let set):
            setOptions(set)
        case .history(let exercise):
            LiftHistorySheet(exercise: exercise)
        case .swap(let exercise):
            SwapSheet(exercise: exercise, plan: exercise.slotKey == nil ? nil : plan) { choice, fromNowOn in
                swap(exercise, to: choice, fromNowOn: fromNowOn)
            }
        case .link(let link):
            links.content(link) { entry in savedFromNowOn(entry) }
        case .note(let exercise):
            NoteSheet(initial: exercise.note ?? "", prompt: String(localized: "How did \(exercise.name) feel?")) {
                log.saveNote($0, on: exercise)
            }
        case .rest:
            RestTimerSheet(
                workout: workout,
                exercise: restExercise,
                upNext: WorkoutProgress(workout).current.map(upNextLine),
                onAdjust: { log.adjustRest(of: workout, by: $0) },
                onSkip: { log.endRest(of: workout) }
            )
        case .picker:
            ExercisePicker { exercise in
                let added = log.add(exercise, to: workout, for: athlete)
                open = added.id
            }
        }
    }

    private func setOptions(_ set: WorkoutSet) -> some View {
        let label = label(of: set)
        var options: [OptionsSheet.Option] = [
            .init(title: "Change weight and reps", systemImage: "slider.horizontal.3") {
                self.sheet = .edit(set, .weight)
            },
            set.type == .warmup
                ? .init(title: "Make it a working set", systemImage: "flame") { log.setType(set, .working) }
                : .init(title: "Make it a warm-up", systemImage: "thermometer.low") { log.setType(set, .warmup) },
        ]
        if set.isLogged {
            options.append(
                .init(title: "Mark as not done", systemImage: "arrow.uturn.backward") { toggle(set, via: .row) })
        }
        return OptionsSheet(
            title: label == "W" ? "Warm-up" : "Set \(label)",
            options: options,
            destructive: ("Delete set", "Delete this set?", { log.delete(set) })
        )
    }
}
