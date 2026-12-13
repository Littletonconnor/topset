import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One row on the live workout's page: a lift (the open card, or a folded
/// line) or a superset (one open card, or its folded lifts held together),
/// each with its ⋯ menus. Folded rows drag to a new place.
extension LiveWorkoutScreen {
    /// The page's list: your AI's waiting change, the stats, every lift and
    /// Add exercise. Its own function, with each row's type spelled out, so
    /// the body type-checks quickly.
    func list(_ progress: WorkoutProgress) -> some View {
        let rows: [ExerciseRow] = ExerciseRow.rows(progress.blocks)
        let count: Int = rows.count
        // Not lazy: a lazy stack guesses the heights of rows off screen, so
        // a card opening while the page scrolls to it lands in the wrong place.
        return VStack(alignment: .leading, spacing: Space.s3) {
            if plan != nil {
                WaitingChangeCard(localDate: workout.localDate, dayKey: workout.dayKey) { id in
                    sheet = .link(.review(proposalID: id))
                }
                .equatable()
            }
            if !progress.entries.isEmpty {
                WorkoutStats(
                    startedAt: workout.startedAt, progress: progress,
                    minutesLeft: progress.minutesLeft(athlete: athlete))
            }
            ForEach(rows) { (row: ExerciseRow) in
                block(row, count: count).id(row.id)
            }
            if count > 0 {
                SecondaryButton("Add exercise", systemImage: "plus") { sheet = .picker }
                    .dropDestination(for: String.self) { items, _ in
                        drop(items, before: nil)
                    }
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
            actions: menuActions(item)
        )
        Group {
            exerciseRow(entry, menu: menu)
        }
        .modifier(removeDialog(for: [item]))
    }

    private func exerciseRow(_ entry: WorkoutProgress.Entry, menu: ExerciseMenu) -> some View {
        let item = entry.exercise
        return ExerciseCard(
            entry: entry,
            isOpen: item.id == open,
            showsLastTime: athlete?.preferences?.showLastTime ?? true,
            menu: menu,
            actions: cardActions(open: { open = item.id }, addSet: { log.addSet(to: item) })
        )
        .dropDestination(for: String.self) { items, _ in
            drop(items, before: item)
        }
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
            Text("Their logged sets go with them. Only today changes. Your program stays the same.")
        }
    }

    @ViewBuilder
    private func supersetRow(_ entries: [WorkoutProgress.Entry], menu: SupersetMenu) -> some View {
        let lifts = entries.map(\.exercise)
        let first = lifts[0]
        if lifts.contains(where: { $0.id == open }) {
            SupersetCard(
                lifts: lifts,
                icons: liftIcons,
                showsLastTime: athlete?.preferences?.showLastTime ?? true,
                menu: menu,
                liftMenu: { liftMenu($0, in: entries) },
                actions: cardActions(addSet: { log.addRound(first) })
            )
            .motionTransition(.fade)
        } else {
            SupersetFoldGroup(
                entries: entries,
                icons: liftIcons,
                menu: menu,
                liftMenu: { liftMenu($0, in: entries) },
                onOpen: { _ in open = first.id },
                onDrop: { drop([$0], before: $1) }
            )
            .dropDestination(for: String.self) { items, _ in
                drop(items, before: first)
            }
            .motionTransition(.fade)
        }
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

    /// The card's actions; `addSet` adds a set, or a round to a superset.
    func cardActions(open: @escaping () -> Void = {}, addSet: @escaping () -> Void) -> ExerciseCard.Actions {
        .init(
            check: { toggle($0, via: .row) },
            edit: { sheet = .edit($0, $1) },
            setOptions: { sheet = .setOptions($0) },
            delete: { set in Motion.animate(.layout) { log.delete(set) } },
            addSet: addSet,
            open: open,
            fold: { self.open = nil },
            asksRPE: rpeSet,
            rate: { rate($0) }
        )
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
            superset: { sheet = .superset(exercise) },
            move: { offset in Motion.animate(.layout) { log.move(exercise, by: offset) } },
            changeFromNowOn: {
                if let plan, let slotKey = exercise.slotKey { sheet = .link(.editFromNowOn(plan, slotKey: slotKey)) }
            },
            ask: {
                if let plan { sheet = .link(.ask(plan, exerciseID: exercise.exerciseID)) }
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
            actions: liftActions(lift)
        )
    }
}

/// One row in the list with its place: a lift on its own, or a superset's
/// lifts. Keyed by its first lift, so moving it keeps its card.
struct ExerciseRow: Identifiable {
    let id: WorkoutExercise.ID
    let index: Int
    let entries: [WorkoutProgress.Entry]

    static func rows(_ blocks: [[WorkoutProgress.Entry]]) -> [ExerciseRow] {
        blocks.indices.compactMap { index in
            blocks[index].first.map { ExerciseRow(id: $0.exercise.id, index: index, entries: blocks[index]) }
        }
    }
}
