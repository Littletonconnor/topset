import DesignSystem
import Store
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// Everything that opens over the live workout.
    enum Sheet: Identifiable {
        case edit(WorkoutSet)
        case setOptions(WorkoutSet)
        case exerciseOptions(WorkoutExercise)
        case picker

        var id: String {
            switch self {
            case .edit(let set): "edit-\(set.id)"
            case .setOptions(let set): "set-\(set.id)"
            case .exerciseOptions(let exercise): "exercise-\(exercise.id)"
            case .picker: "picker"
            }
        }
    }

    var log: WorkoutLog { WorkoutLog(context: context) }

    func perform(_ action: ActionDock.Action) {
        switch action {
        case .log(let set, _): toggle(set, via: .dock)
        case .addExercise: sheet = .picker
        case .finish: finish()
        }
    }

    /// The check: logs a planned set as shown, or takes a logged one back.
    func toggle(_ set: WorkoutSet, via: WorkoutSet.Via) {
        guard !set.isLogged else {
            log.unlog(set)
            if rpeSet?.id == set.id { rpeSet = nil }
            return
        }
        restExercise = set.exercise?.name
        log.log(set, via: via, restSeconds: RestPolicy.seconds(after: set, athlete: athlete))
        logTick += 1
        rpeSet = RestPolicy.asksForRPE(after: set, athlete: athlete) ? set : nil
    }

    func rate(_ rpe: Double?) {
        if let set = rpeSet, let rpe { log.rate(set, rpe: rpe) }
        rpeSet = nil
    }

    func finish() {
        RestNotification.cancel()
        if let result = log.finish(workout) {
            WorkoutActivity.end(workoutID: workout.id)
            onFinished(result)
        } else {
            confirmingDiscard = true
        }
    }

    func discard() {
        WorkoutActivity.end(workoutID: workout.id)
        RestNotification.cancel()
        log.discard(workout)
        onDiscarded()
    }

    /// Waits for the rest timer to reach zero, then taps the lifter on the wrist.
    func waitForRestToEnd() async {
        guard let ends = workout.restEndsAt else { return }
        let remaining = ends.timeIntervalSinceNow
        guard remaining > 0 else { return }
        try? await Task.sleep(for: .seconds(remaining))
        guard !Task.isCancelled else { return }
        restOverTick += 1
    }

    @ViewBuilder
    func sheetContent(_ sheet: Sheet) -> some View {
        switch sheet {
        case .edit(let set):
            SetEditorSheet(
                set: set,
                label: label(of: set),
                gym: athlete?.defaultGym?.input ?? .standard,
                steps: athlete?.preferences?.steps ?? .standard
            ) { load, reps in
                log.update(set, loadLb: load, reps: reps)
            }
        case .setOptions(let set):
            setOptions(set)
        case .exerciseOptions(let exercise):
            exerciseOptions(exercise)
        case .picker:
            ExercisePicker { exercise in
                log.add(exercise, to: workout, for: athlete)
            }
        }
    }

    private func setOptions(_ set: WorkoutSet) -> some View {
        let label = label(of: set)
        var options: [OptionsSheet.Option] = [
            .init(title: "Change weight and reps", systemImage: "slider.horizontal.3") { self.sheet = .edit(set) },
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

    private func exerciseOptions(_ exercise: WorkoutExercise) -> some View {
        OptionsSheet(
            title: exercise.name,
            options: [
                .init(title: "Add a set", systemImage: "plus") { log.addSet(to: exercise) },
                .init(title: "Add a warm-up set", systemImage: "thermometer.low") {
                    log.addSet(to: exercise, warmup: true)
                },
                .init(title: "Add another exercise", systemImage: "list.bullet") { self.sheet = .picker },
            ],
            destructive: ("Remove exercise", "Remove \(exercise.name) and its sets?", { log.remove(exercise) })
        )
    }
}
