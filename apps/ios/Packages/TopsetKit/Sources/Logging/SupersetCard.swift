import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// A superset, open: one card with the rest after each round and ⋯ for the
/// whole superset, a line per lift (its letter over the Set column, its ⋯
/// over the check), then one table in the order the sets are done: 1A, 1B,
/// 2A, 2B. Every column has the same fixed width as a single lift's table,
/// so the numbers line up row to row; only Last time stretches, and it
/// clips. Tap the Superset row to fold it.
struct SupersetCard: View {
    let lifts: [WorkoutExercise]
    /// Shared with the folded group, so the drawings glide between the two.
    let icons: Namespace.ID
    let showsLastTime: Bool
    let menu: SupersetMenu
    let liftMenu: (WorkoutExercise) -> SupersetLiftMenu
    let actions: ExerciseCard.Actions

    /// Each lift's stats, for last time.
    @Query private var stats: [ExerciseStats]

    init(
        lifts: [WorkoutExercise], icons: Namespace.ID, showsLastTime: Bool, menu: SupersetMenu,
        liftMenu: @escaping (WorkoutExercise) -> SupersetLiftMenu, actions: ExerciseCard.Actions
    ) {
        self.lifts = lifts
        self.icons = icons
        self.showsLastTime = showsLastTime
        self.menu = menu
        self.liftMenu = liftMenu
        self.actions = actions
        let ids = lifts.map(\.exerciseID)
        _stats = Query(FetchDescriptor<ExerciseStats>(predicate: #Predicate { ids.contains($0.exerciseID) }))
    }

    var body: some View {
        let sets = SupersetOrder.sets(of: lifts)
        let next = sets.first { !$0.isLogged }
        let last = lastSets
        VStack(alignment: .leading, spacing: Space.s2) {
            header
            ForEach(lifts) { lift in liftLine(lift) }
            SetTableHeader(setWidth: SetTable.supersetSet, showsLastTime: !last.isEmpty, timed: allTimed)
            ForEach(sets) { set in
                SetRow(
                    set: set,
                    label: label(of: set),
                    phase: set.isLogged ? .done : set.id == next?.id ? .current : .upcoming,
                    last: last.isEmpty ? nil : .some(lastText(of: set, in: last)),
                    timed: isTimed(set.exercise),
                    asksRPE: actions.asksRPE?.id == set.id,
                    onRate: actions.rate,
                    onCheck: { actions.check(set) },
                    onEdit: { actions.edit(set, $0) },
                    onOptions: { actions.setOptions(set) },
                    onDelete: { actions.delete(set) },
                    labelWidth: SetTable.supersetSet
                )
            }
            Button(action: actions.addSet) {
                Label("Add round", glyph: "plus")
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
            }
            .buttonStyle(.plain)
            .padding(.top, Space.s1)
        }
        .padding(.horizontal, Space.s2)
        .padding(.vertical, Space.s3)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }

    /// "Superset · rest 1:30 after each round", and ⋯ for the superset.
    private var header: some View {
        HStack(spacing: Space.s1) {
            Button(action: actions.fold) {
                HStack(spacing: Space.s1) {
                    Text("Superset").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: "· " + Self.restLine(lifts))
                        .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: HitTarget.min)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHint("Folds the superset")
            Menu {
                menu
            } label: {
                dots.frame(width: SetTable.check, height: HitTarget.min)
            }
            .accessibilityLabel("Options for the superset")
        }
        .padding(.horizontal, Space.s1)
        .contextMenu { menu }
    }

    /// One lift: its letter over the Set column, its ⋯ over the check.
    private func liftLine(_ lift: WorkoutExercise) -> some View {
        let liftMenu = liftMenu(lift)
        return HStack(spacing: Space.s1) {
            Text(verbatim: lift.supersetPlace ?? "")
                .font(.caption.weight(.bold))
                .foregroundStyle(Palette.onAccent)
                .frame(width: 22, height: 22)
                .background(Palette.accent, in: .circle)
                .frame(width: SetTable.supersetSet)
                .accessibilityHidden(true)
            ExerciseIcon(lift.exerciseID, size: 32)
                .matchedGeometryEffect(id: lift.id, in: icons)
            VStack(alignment: .leading, spacing: 1) {
                Text(lift.name).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink).lineLimit(1)
                Text(verbatim: ExerciseCard.planLine(lift))
                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2).lineLimit(1)
            }
            .padding(.leading, Space.s1)
            Spacer(minLength: 0)
            Menu {
                liftMenu
            } label: {
                dots.frame(width: SetTable.check, height: HitTarget.min)
            }
            .accessibilityLabel("Options for \(lift.name)")
        }
        .padding(.horizontal, Space.s1)
        .contextMenu { liftMenu }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("\(lift.supersetPlace ?? ""), \(lift.name)"))
    }

    private var dots: some View {
        Image(glyph: "ellipsis")
            .font(.callout.weight(.bold))
            .foregroundStyle(Palette.ink2)
            .frame(width: 32, height: 32)
            .background(Palette.fillControl, in: .circle)
            .contentShape(.rect)
    }

    /// "1A", "2B", "WA".
    private func label(of set: WorkoutSet) -> String {
        WorkoutProgress.label(of: set, in: set.exercise?.orderedSets ?? [set])
    }

    private func isTimed(_ lift: WorkoutExercise?) -> Bool {
        lift.flatMap { Catalog.exercise($0.exerciseID)?.tracking } == .time
    }

    private var allTimed: Bool { lifts.allSatisfy { isTimed($0) } }

    /// Each lift's last session, from before this workout began, by catalog slug.
    private var lastSets: [String: [SetInput]] {
        guard showsLastTime, let started = lifts.first?.workout?.startedAt else { return [:] }
        var result: [String: [SetInput]] = [:]
        for stat in stats where stat.lastPerformedAt < started { result[stat.exerciseID] = stat.lastSets }
        return result
    }

    /// The same set of the same lift last time, or nil past its end.
    private func lastText(of set: WorkoutSet, in last: [String: [SetInput]]) -> String? {
        guard let lift = set.exercise, let sets = last[lift.exerciseID], let round = SupersetOrder.round(of: set)
        else { return nil }
        return ExerciseReadout.last(round, of: sets)
    }

    /// "rest 1:30 after each round".
    static func restLine(_ lifts: [WorkoutExercise]) -> String {
        let seconds = lifts.first?.supersetRestSeconds ?? lifts.last.map { Catalog.defaultRest($0.exerciseID) } ?? 90
        return String(localized: "rest \(PlanText.rest(seconds)) after each round")
    }
}
