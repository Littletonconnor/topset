import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The live workout's lifts: the strip across the top, and the page of the
/// lift or superset you're on under it, each with its ⋯ menus.
extension LiveWorkoutScreen {
    /// The strip: every lift and superset, the one on screen ringed.
    func strip(_ progress: WorkoutProgress) -> some View {
        let rows: [ExerciseRow] = ExerciseRow.rows(progress.blocks)
        return LiftStrip(
            rows: rows,
            selected: shownRow(rows)?.id,
            onSelect: { row in open = row.id },
            onAdd: { sheet = .picker },
            onDrop: { items, before in drop(items, before: before) }
        )
    }

    /// The row on screen: the one holding the open lift, else the last one.
    func shownRow(_ rows: [ExerciseRow]) -> ExerciseRow? {
        rows.first { row in row.entries.contains { $0.exercise.id == open } } ?? rows.last
    }

    /// The page under the strip: your AI's waiting change, then the lift or
    /// superset on screen. Its own function, with each type spelled out, so
    /// the body type-checks quickly.
    func page(_ progress: WorkoutProgress) -> some View {
        let rows: [ExerciseRow] = ExerciseRow.rows(progress.blocks)
        let count: Int = rows.count
        let row: ExerciseRow? = shownRow(rows)
        return VStack(alignment: .leading, spacing: Space.s4) {
            if plan != nil {
                WaitingChangeCard(localDate: workout.localDate, dayKey: workout.dayKey) { id in
                    sheet = .link(.review(proposalID: id))
                }
                .equatable()
            }
            if let row {
                block(row, count: count)
            }
        }
    }

    @ViewBuilder
    func block(_ row: ExerciseRow, count: Int) -> some View {
        if row.entries.count > 1 {
            superset(row.entries, index: row.index, count: count)
        } else if let entry = row.entries.first {
            exercise(entry, index: row.index, count: count)
        }
    }

    @ViewBuilder
    func exercise(_ entry: WorkoutProgress.Entry, index: Int, count: Int) -> some View {
        let item = entry.exercise
        let menu = ExerciseMenu(
            hasNote: item.note != nil,
            isFirst: index == 0,
            isLast: index == count - 1,
            canSkip: entry.loggedCount > 0 && !entry.isDone,
            canSwap: entry.loggedCount == 0 || !entry.isDone,
            inProgram: item.slotKey.map { plan?.slotKeys.contains($0) ?? false } ?? false,
            canSuperset: !supersetCandidates(for: [item]).isEmpty,
            loadMode: item.canSwitchLoad ? item.loadMode : nil,
            warmsUp: Self.warmsUp(item),
            warmUps: entry.sets.count(where: { $0.type == .warmup }),
            actions: menuActions(item)
        )
        Group {
            exerciseRow(entry, menu: menu)
        }
        .modifier(removeDialog(for: [item]))
    }

    private func exerciseRow(_ entry: WorkoutProgress.Entry, menu: ExerciseMenu) -> some View {
        let item = entry.exercise
        return LiftPage(
            entry: entry,
            showsLastTime: athlete?.preferences?.showLastTime ?? true,
            calibration: calibrating[item.exerciseID],
            menu: menu,
            actions: cardActions(addSet: { log.addSet(to: item) }),
            pinned: athlete?.pinnedNote(for: item.exerciseID).map { text in
                LiftPage.Pinned(text: text) { sheet = .pinnedNote(item) }
            }
        )
    }

    /// Whether the lift takes a weight, so warm-ups make sense.
    static func warmsUp(_ exercise: WorkoutExercise) -> Bool {
        let tracking = Catalog.exercise(exercise.exerciseID)?.tracking
        return tracking == nil || tracking == .weightReps
    }

    @ViewBuilder
    func superset(_ entries: [WorkoutProgress.Entry], index: Int, count: Int) -> some View {
        let lifts = entries.map(\.exercise)
        let first = lifts[0]
        let menu = SupersetMenu(
            isFirst: index == 0,
            isLast: index == count - 1,
            canRemoveRound: WorkoutLog.canRemoveRound(first),
            actions: supersetActions(first)
        )
        Group {
            supersetRow(entries, menu: menu)
        }
        .modifier(removeDialog(for: lifts))
        .confirmationDialog(
            "Remove the superset's lifts?",
            isPresented: Binding(
                get: { removingSuperset?.id == first.id }, set: { if !$0 { removingSuperset = nil } }),
            titleVisibility: .visible
        ) {
            Button("Remove from today", role: .destructive) { removeSuperset(first) }
        } message: {
            Text("Their logged sets go with them. Your program stays the same.")
        }
    }

    private func supersetRow(_ entries: [WorkoutProgress.Entry], menu: SupersetMenu) -> some View {
        let lifts = entries.map(\.exercise)
        let first = lifts[0]
        return SupersetCard(
            lifts: lifts,
            showsLastTime: athlete?.preferences?.showLastTime ?? true,
            menu: menu,
            liftMenu: { liftMenu($0, in: entries) },
            actions: cardActions(addSet: { log.addRound(first) })
        )
    }

    /// "Remove Bench Press?" on the card whose ⋯ asked, so iOS points the dialog at it.
    func removeDialog(for lifts: [WorkoutExercise]) -> RemoveExerciseDialog {
        let ids = Set(lifts.map(\.id))
        let asked = removing.flatMap { ids.contains($0.id) ? $0 : nil }
        return RemoveExerciseDialog(
            exercise: asked,
            message: asked.map(removeMessage) ?? "",
            canRemoveFromProgram: asked.map(canRemoveFromProgram) ?? false,
            actions: .init(
                cancel: { removing = nil },
                remove: { remove($0) },
                removeFromProgram: { removeFromProgram($0) },
                skip: { skip($0) }
            )
        )
    }

    /// The page's actions; `addSet` adds a set, or a round to a superset.
    func cardActions(addSet: @escaping () -> Void) -> LiftPage.Actions {
        .init(
            check: { toggle($0, via: .row) },
            edit: { sheet = .edit($0, $1) },
            menu: { setMenu($0) },
            drop: { items, onto in dropSets(items, onto: onto) },
            addSet: addSet,
            asksRPE: rpeSet,
            rate: { rate($0) },
            hold: hold
        )
    }

    /// A set's long-press menu.
    func setMenu(_ set: WorkoutSet) -> SetMenu {
        let sets = set.exercise?.orderedSets ?? []
        return SetMenu(
            isWarmup: set.type == .warmup,
            isLogged: set.isLogged,
            isFirst: sets.first?.id == set.id,
            isLast: sets.last?.id == set.id,
            actions: .init(
                edit: { sheet = .edit(set, .weight) },
                switchType: { log.setType(set, set.type == .warmup ? .working : .warmup) },
                markNotDone: { toggle(set, via: .row) },
                move: { offset in Motion.animate(.layout) { log.moveSet(set, by: offset) } },
                delete: { Motion.animate(.layout) { log.delete(set) } }
            )
        )
    }

    /// A set dragged onto another of the same lift takes its place.
    func dropSets(_ items: [String], onto: WorkoutSet) -> Bool {
        guard let id = items.compactMap(LiftDrag.setID).first, id != onto.id,
            let set = onto.exercise?.orderedSets.first(where: { $0.id == id })
        else { return false }
        Motion.animate(.layout) { log.moveSet(set, onto: onto) }
        return true
    }

    /// What the ⋯ menu on `exercise` does.
    func menuActions(_ exercise: WorkoutExercise) -> ExerciseMenu.Actions {
        ExerciseMenu.Actions(
            history: { sheet = .history(exercise) },
            warmUp: { sheet = .warmUp(exercise) },
            swap: { sheet = .swap(exercise) },
            note: { sheet = .note(exercise) },
            addSet: { warmup in
                log.addSet(to: exercise, warmup: warmup)
                open = exercise.id
            },
            addsWeight: { adds in Motion.animate(.layout) { log.setAddsWeight(adds, on: exercise) } },
            superset: { sheet = .superset(exercise) },
            move: { offset in Motion.animate(.layout) { log.move(exercise, by: offset) } },
            changeFromNowOn: {
                if let plan, let slotKey = exercise.slotKey { sheet = .link(.editFromNowOn(plan, slotKey: slotKey)) }
            },
            skip: { skip(exercise) },
            remove: { removing = exercise }
        )
    }

    private func liftMenu(_ lift: WorkoutExercise, in entries: [WorkoutProgress.Entry]) -> SupersetLiftMenu {
        let entry = entries.first { $0.exercise.id == lift.id }
        return SupersetLiftMenu(
            name: lift.name,
            hasNote: lift.note != nil,
            canSwap: entry.map { $0.loggedCount == 0 || !$0.isDone } ?? true,
            index: entries.firstIndex { $0.exercise.id == lift.id } ?? 0,
            count: entries.count,
            loadMode: lift.canSwitchLoad ? lift.loadMode : nil,
            actions: liftActions(lift)
        )
    }
}
