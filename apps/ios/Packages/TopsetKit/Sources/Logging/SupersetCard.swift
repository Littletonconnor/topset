import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A superset's page on the live workout: its title with the rest after each
/// round and ⋯ for the whole superset, a line per lift with its letter and
/// its ⋯, then the sets in the order they're done: 1A, 1B, 2A, 2B, each
/// folded to a line but the one you're on, which opens into a card.
struct SupersetCard: View {
    let lifts: [WorkoutExercise]
    let showsLastTime: Bool
    let menu: SupersetMenu
    let liftMenu: (WorkoutExercise) -> SupersetLiftMenu
    let dialogs: Dialogs
    let actions: LiftPage.Actions

    /// The questions the ⋯ menus ask, each drawn from the ⋯ that asked.
    struct Dialogs {
        let superset: RemoveSupersetDialog
        let lift: (WorkoutExercise) -> RemoveExerciseDialog
    }

    /// Each lift's stats, for last time.
    @Query private var stats: [ExerciseStats]

    init(
        lifts: [WorkoutExercise], showsLastTime: Bool, menu: SupersetMenu,
        liftMenu: @escaping (WorkoutExercise) -> SupersetLiftMenu, dialogs: Dialogs, actions: LiftPage.Actions
    ) {
        self.lifts = lifts
        self.showsLastTime = showsLastTime
        self.menu = menu
        self.liftMenu = liftMenu
        self.dialogs = dialogs
        self.actions = actions
        let ids = lifts.map(\.exerciseID)
        _stats = Query(FetchDescriptor<ExerciseStats>(predicate: #Predicate { ids.contains($0.exerciseID) }))
    }

    var body: some View {
        let sets = SupersetOrder.sets(of: lifts)
        let open = ExerciseSets.openSet(sets, typing: actions.typing?.set)
        let last = lastSets
        VStack(alignment: .leading, spacing: Space.s1) {
            header
            ForEach(lifts) { lift in liftLine(lift) }
                .padding(.bottom, Space.s1)
            ForEach(sets) { set in
                let columns = set.exercise?.columns ?? SetColumns(tracking: .weightReps, loadMode: .weight)
                if set.id == open?.id {
                    SetCard(
                        set: set,
                        label: label(of: set),
                        columns: columns,
                        typing: actions.typing?.set.id == set.id ? actions.typing : nil,
                        takesRPE: actions.takesRPE(set),
                        targetRPE: ExerciseReadout.targetRPE(set.exercise?.rpeRange),
                        lastLine: lastLine(of: set, in: last),
                        hold: actions.hold?.setID == set.id ? actions.hold : nil,
                        actions: actions.sets
                    )
                    .padding(.vertical, Space.s1)
                } else {
                    SetLine(
                        set: set, label: label(of: set), columns: columns,
                        asksRPE: actions.asksRPE?.id == set.id, actions: actions.sets)
                }
            }
            Button(action: actions.addSet) {
                Label("Add round", glyph: "plus")
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                    .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            }
            .buttonStyle(.plain)
            .padding(.top, Space.s2)
        }
    }

    /// "Superset", "rest 1:30 after each round", and ⋯ for the superset.
    private var header: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Superset").font(.topsetTitle1).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: Self.restLine(lifts))
                    .font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            MoreMenu("More for the superset", placement: .inline) { menu }
                .modifier(dialogs.superset)
        }
        .padding(.leading, Space.s1)
        .contextMenu { menu }
    }

    /// One lift: its letter over the Set column, its ⋯ over the check.
    private func liftLine(_ lift: WorkoutExercise) -> some View {
        let liftMenu = liftMenu(lift)
        return HStack(spacing: Space.s1) {
            StepNumber(letter: lift.supersetPlace ?? "")
            ExerciseIcon(lift.exerciseID, size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(lift.name).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink).lineLimit(1)
                Text(verbatim: LiftPage.planLine(lift))
                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2).lineLimit(1)
            }
            .padding(.leading, Space.s1)
            Spacer(minLength: 0)
            MoreMenu("More for \(lift.name)", placement: .inline, width: HitTarget.min) { liftMenu }
                .modifier(dialogs.lift(lift))
        }
        .padding(.horizontal, Space.s1)
        .contextMenu { liftMenu }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("\(lift.supersetPlace ?? ""), \(lift.name)"))
    }

    /// "1A", "2B", "WA".
    private func label(of set: WorkoutSet) -> String {
        WorkoutProgress.label(of: set, in: set.exercise?.orderedSets ?? [set])
    }

    /// Each lift's last session, from before this workout began, by catalog slug.
    private var lastSets: [String: [SetInput]] {
        guard showsLastTime, let started = lifts.first?.workout?.startedAt else { return [:] }
        var result: [String: [SetInput]] = [:]
        for stat in stats where stat.lastPerformedAt < started { result[stat.exerciseID] = stat.lastSets }
        return result
    }

    /// "Last time 110 × 8": the same set of the same lift last time; "First
    /// time" on a lift with no history; nil for a warm-up or past its end.
    private func lastLine(of set: WorkoutSet, in last: [String: [SetInput]]) -> String? {
        guard showsLastTime, set.type != .warmup, let lift = set.exercise else { return nil }
        guard stats.contains(where: { $0.exerciseID == lift.exerciseID }) else {
            return String(localized: "First time")
        }
        guard let sets = last[lift.exerciseID], let round = SupersetOrder.round(of: set),
            let figure = ExerciseReadout.last(round, of: sets, columns: lift.columns)
        else { return nil }
        return String(localized: "Last time \(figure)")
    }

    /// "rest 1:30 after each round".
    static func restLine(_ lifts: [WorkoutExercise]) -> String {
        let seconds = lifts.first?.supersetRestSeconds ?? lifts.last.map { Catalog.defaultRest($0.exerciseID) } ?? 90
        return String(localized: "rest \(PlanText.rest(seconds)) after each round")
    }
}
