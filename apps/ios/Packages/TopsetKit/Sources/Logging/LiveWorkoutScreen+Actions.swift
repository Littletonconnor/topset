import DesignSystem
import Store
import SwiftUI
import Training

extension LiveWorkoutScreen {
    /// Everything that opens over the live workout.
    enum Sheet: Identifiable {
        case edit(WorkoutSet, SetEntry.Field)
        case setOptions(WorkoutSet)
        case history(WorkoutExercise)
        case swap(WorkoutExercise)
        case note(WorkoutExercise)
        case picker

        var id: String {
            switch self {
            case .edit(let set, _): "edit-\(set.id)"
            case .setOptions(let set): "set-\(set.id)"
            case .history(let exercise): "history-\(exercise.id)"
            case .swap(let exercise): "swap-\(exercise.id)"
            case .note(let exercise): "note-\(exercise.id)"
            case .picker: "picker"
            }
        }
    }

    var log: WorkoutLog { WorkoutLog(context: context) }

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
        advance(from: set.exercise)
    }

    /// The lift's last set was just logged: fold it and open the next one with sets left.
    private func advance(from exercise: WorkoutExercise?) {
        let progress = WorkoutProgress(workout)
        guard let exercise, exercise.id == open, progress.entry(exercise.id)?.isDone == true else { return }
        open = progress.nextOpen(after: exercise.id)?.exercise.id
    }

    /// What the ⋯ menu on `exercise` does.
    func menuActions(_ exercise: WorkoutExercise) -> ExerciseMenu.Actions {
        ExerciseMenu.Actions(
            history: { sheet = .history(exercise) },
            swap: { sheet = .swap(exercise) },
            note: { sheet = .note(exercise) },
            addSet: { warmup in
                log.addSet(to: exercise, warmup: warmup)
                open = exercise.id
            },
            move: { offset in log.move(exercise, by: offset) },
            skip: { skip(exercise) },
            remove: { removing = exercise }
        )
    }

    func skip(_ exercise: WorkoutExercise) {
        let wasOpen = exercise.id == open
        log.skip(exercise)
        if wasOpen { open = WorkoutProgress(workout).opening }
    }

    func remove(_ exercise: WorkoutExercise) {
        let wasOpen = exercise.id == open
        log.remove(exercise)
        if wasOpen { open = WorkoutProgress(workout).opening }
    }

    func removeMessage(_ exercise: WorkoutExercise) -> String {
        let logged = exercise.sets.count(where: \.isLogged)
        guard logged > 0 else { return String(localized: "Only today changes. Your program stays the same.") }
        guard logged != 1 else {
            return String(localized: "The logged set goes with it. Only today changes. Your program stays the same.")
        }
        return String(localized: "\(logged) logged sets go with it. Only today changes. Your program stays the same.")
    }

    /// Finish straight away when every set is logged; otherwise say what's left first.
    func askToFinish() {
        let progress = WorkoutProgress(workout)
        if progress.loggedCount > 0, progress.loggedCount < progress.totalCount {
            confirmingFinish = true
        } else {
            finish()
        }
    }

    var finishMessage: String {
        let left = WorkoutLog.setsLeft(in: workout)
        guard left != 1 else {
            return String(localized: "1 set isn't logged. It's left out of the workout you save.")
        }
        return String(localized: "\(left) sets aren't logged. They're left out of the workout you save.")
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

    /// Shows the rest in the dock until it reaches zero, then taps the lifter
    /// on the wrist and brings the Log button back.
    func waitForRestToEnd() async {
        let remaining = workout.restEndsAt?.timeIntervalSinceNow ?? 0
        resting = remaining > 0
        guard remaining > 0 else { return }
        try? await Task.sleep(for: .seconds(remaining))
        guard !Task.isCancelled else { return }
        resting = false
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
        case .history(let exercise):
            LiftHistorySheet(exercise: exercise)
        case .swap(let exercise):
            SwapSheet(exercise: exercise) { choice in
                let wasOpen = exercise.id == open
                if let added = log.swap(exercise, for: choice, athlete: athlete), wasOpen { open = added.id }
            }
        case .note(let exercise):
            NoteSheet(initial: exercise.note ?? "", prompt: String(localized: "How did \(exercise.name) feel?")) {
                log.saveNote($0, on: exercise)
            }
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
