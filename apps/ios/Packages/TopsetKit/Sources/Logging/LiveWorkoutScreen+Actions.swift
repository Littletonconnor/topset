import DesignSystem
import Store
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// Everything that opens over the live workout.
    enum Sheet: Identifiable {
        case edit(WorkoutSet, SetEntry.Field)
        case setOptions(WorkoutSet)
        case exerciseOptions(WorkoutExercise)
        case picker

        var id: String {
            switch self {
            case .edit(let set, _): "edit-\(set.id)"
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
    /// A set that needs a weight and has none opens the keypad instead, so
    /// nothing is logged as "–".
    func toggle(_ set: WorkoutSet, via: WorkoutSet.Via) {
        if !set.isLogged, set.loadLb == nil, SetEntrySheet.loadsWeight(set) {
            sheet = .edit(set, .weight)
            return
        }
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

    /// Saves what the keypad holds and, for a set not yet logged, logs it.
    func commit(_ set: WorkoutSet, loadLb: Double?, reps: Int?, rpe: Double?) {
        log.update(set, loadLb: loadLb, reps: reps)
        if rpe != set.rpe { log.rate(set, rpe: rpe) }
        guard !set.isLogged else { return }
        toggle(set, via: .row)
        if rpe != nil { rpeSet = nil }
    }

    func entryContext(_ set: WorkoutSet) -> SetEntrySheet.Context {
        let sets = set.exercise?.orderedSets ?? [set]
        let before = sets.prefix { $0.id != set.id }.last { $0.reps != nil }
        return SetEntrySheet.Context(
            set: set,
            label: label(of: set),
            target: set.exercise.flatMap(SetEntrySheet.target),
            lastTime: showsLastTime ? set.exercise?.lastTime.map { "Last time \($0)" } : nil,
            previous: before.map { (label: label(of: $0), loadLb: $0.loadLb, reps: $0.reps) },
            asksRPE: RestPolicy.asksForRPE(after: set, athlete: athlete),
            gym: isBarbell(set) ? athlete?.defaultGym?.input ?? .standard : nil
        )
    }

    private var showsLastTime: Bool { athlete?.preferences?.showLastTime ?? true }

    private func isBarbell(_ set: WorkoutSet) -> Bool {
        set.exercise.flatMap { Catalog.exercise($0.exerciseID) }?.loadingType == .barbell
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
        case .edit(let set, let field):
            SetEntrySheet(entryContext(set), field: field) { load, reps, rpe in
                commit(set, loadLb: load, reps: reps, rpe: rpe)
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
