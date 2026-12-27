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
            selected: shownRow(rows, progress)?.id,
            onSelect: { row in open = row.id },
            onAdd: { sheet = .picker },
            onMove: { id, before in moveRow(id, before: before) }
        )
    }

    /// The row on screen; see `ExerciseRow.shown`. The first look is already
    /// at the lift it opens on, so no page slides by.
    func shownRow(_ rows: [ExerciseRow], _ progress: WorkoutProgress) -> ExerciseRow? {
        ExerciseRow.shown(open: didOpen ? open : firstLift(progress), opening: progress.opening, in: rows)
    }

    /// One page of the pager: your AI's waiting change, then the lift or
    /// superset; with no lifts, the change alone. Its own function, with each
    /// type spelled out, so the body type-checks quickly.
    func page(_ row: ExerciseRow?, count: Int) -> some View {
        VStack(alignment: .leading, spacing: Space.s4) {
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
        let why = WhyThisWeight.parts(whyFacts(entry))
        let menu = ExerciseMenu(
            hasNote: item.note != nil,
            canSwap: entry.loggedCount == 0 || !entry.isDone,
            inProgram: item.slotKey.map { plan?.slotKeys.contains($0) ?? false } ?? false,
            style: SetsSheet.name(of: item.scheme),
            hasWhy: why != nil,
            hasCues: guided(item) != nil,
            actions: menuActions(item, why: why ?? [])
        )
        exerciseRow(entry, menu: menu)
    }

    private func exerciseRow(_ entry: WorkoutProgress.Entry, menu: ExerciseMenu) -> some View {
        let item = entry.exercise
        return VStack(alignment: .leading, spacing: Space.s3) {
            lighterDayNotice(for: item)
            takenLiftNotice(for: item)
            if entry.loggedCount == 0, item.id == firstBackFromBreak {
                // Welcoming, and silent on the gap: the weeks and the new load are in Why this weight.
                Notice(
                    .info, systemImage: "hand.wave", title: Text("First day back"),
                    detail: Text("Weights start lighter. Why this weight shows how much."))
            }
            LiftPage(
                entry: entry, attempts: attemptLift(item),
                calibration: calibrating[item.exerciseID], menu: menu, removeDialog: removeDialog(for: [item]),
                actions: cardActions(addSet: { log.addSet(to: item) }),
                pinned: pinnedLine(for: item)
            )
        }
    }

    /// The lift as the catalog has it, when it has a guide: every lift but the lifter's own.
    func guided(_ exercise: WorkoutExercise) -> CatalogExercise? {
        exercise.exerciseID.hasPrefix("cx_") ? nil : Catalog.exercise(exercise.exerciseID)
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
        supersetRow(entries, menu: menu)
    }

    private func supersetRow(_ entries: [WorkoutProgress.Entry], menu: SupersetMenu) -> some View {
        let lifts = entries.map(\.exercise)
        let first = lifts[0]
        return SupersetCard(
            lifts: lifts,
            menu: menu,
            liftMenu: { liftMenu($0, in: entries) },
            pinned: { pinnedLine(for: $0) },
            dialogs: .init(
                superset: RemoveSupersetDialog(
                    isPresented: Binding(
                        get: { removingSuperset?.id == first.id }, set: { if !$0 { removingSuperset = nil } }),
                    onRemove: { removeSuperset(first) }
                ),
                lift: { removeDialog(for: [$0]) }
            ),
            actions: cardActions(addSet: { log.addRound(first) })
        )
    }

    /// "Remove Bench Press?", put on the ⋯ that asked, so iOS draws the dialog from it.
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
            sets: SetActions(
                check: { set in check(set) },
                edit: { set, field in type(set, field) },
                menu: { set in setMenu(set) },
                drop: { items, onto in dropSets(items, onto: onto) }
            ),
            addSet: addSet,
            typing: shownTyping,
            takesRPE: { set in !isAttempt(set) && RestPolicy.asksForRPE(after: set, athlete: athlete) },
            hold: hold,
            newBestBand: newBestBand,
            plates: { set in plates(for: set) },
            gym: gym,
            best: { exercise in
                exercise.liveBest(
                    previousBestLb: priorBests[exercise.exerciseID],
                    isCalibrating: calibrating[exercise.exerciseID] != nil)
            }
        )
    }

    /// A set's long-press menu.
    func setMenu(_ set: WorkoutSet) -> SetMenu {
        SetMenu(
            set: set,
            actions: .init(
                edit: { type(set, set.exercise.map { SetLine.firstField($0.columns) } ?? .weight) },
                switchType: { log.setType(set, set.type == .warmup ? .working : .warmup) },
                markNotDone: { toggle(set, via: .row) },
                move: { offset in Motion.animate(.layout) { log.moveSet(set, by: offset) } },
                delete: { deleteSet(set) }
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
    func menuActions(_ exercise: WorkoutExercise, why: [WhyThisWeight.Part]) -> ExerciseMenu.Actions {
        ExerciseMenu.Actions(
            history: { sheet = .history(exercise) },
            howTo: { if let lift = guided(exercise) { sheet = .howTo(lift) } },
            why: { sheet = .why(exercise, why) },
            swap: { sheet = .swap(exercise) },
            hurts: { sheet = .hurts(exercise) },
            note: { sheet = .note(exercise) },
            sets: { sheet = .sets(exercise) },
            changeFromNowOn: {
                if let plan, let slotKey = exercise.slotKey { sheet = .link(.editFromNowOn(plan, slotKey: slotKey)) }
            },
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
