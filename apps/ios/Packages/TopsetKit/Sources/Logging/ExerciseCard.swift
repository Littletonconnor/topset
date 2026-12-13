import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// One lift on the live workout, open or folded. It is the same view in
/// both states, so opening it grows the card under a header that stays put:
/// the drawing, name and ⋯ never jump or fade between two copies. Folded, it
/// is one line (what you did, the set you're on, or the target and last
/// time); open, Hevy's table follows, every set beside the same set last
/// time. Tap the header to open or fold it; press and hold it for its menu,
/// or drag it to a new place.
struct ExerciseCard: View {
    let entry: WorkoutProgress.Entry
    let isOpen: Bool
    let showsLastTime: Bool
    let menu: ExerciseMenu
    let actions: Actions

    /// What the card can ask the workout for.
    struct Actions {
        let check: (WorkoutSet) -> Void
        let edit: (WorkoutSet, SetEntry.Field) -> Void
        let setOptions: (WorkoutSet) -> Void
        /// Swipe left on a set.
        let delete: (WorkoutSet) -> Void
        let addSet: () -> Void
        let open: () -> Void
        let fold: () -> Void
        /// The set whose RPE is still to ask, and how to record it.
        let asksRPE: WorkoutSet?
        let rate: (Double) -> Void
    }

    /// The lift's stats, for last time.
    @Query var stats: [ExerciseStats]

    init(entry: WorkoutProgress.Entry, isOpen: Bool, showsLastTime: Bool, menu: ExerciseMenu, actions: Actions) {
        self.entry = entry
        self.isOpen = isOpen
        self.showsLastTime = showsLastTime
        self.menu = menu
        self.actions = actions
        let exerciseID = entry.exercise.exerciseID
        _stats = Query(FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID }))
    }

    var exercise: WorkoutExercise { entry.exercise }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            header
            if isOpen {
                details.motionTransition(.fade)
            }
        }
        .padding(.horizontal, Space.s2)
        .padding(.vertical, Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
        // The sets fade inside the card as it grows and shrinks, never over the lift below.
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private var header: some View {
        HStack(spacing: Space.s3) {
            Button(action: isOpen ? actions.fold : actions.open) {
                HStack(spacing: Space.s3) {
                    ExerciseIcon(exercise.exerciseID, size: 40, style: isOpen ? .current : .plain)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.name)
                            .font(.topsetHeadline)
                            .foregroundStyle(entry.isDone && !isOpen ? Palette.ink2 : Palette.ink)
                            .lineLimit(isOpen ? 2 : 1)
                        Text(verbatim: isOpen ? Self.planLine(exercise) : ExerciseFoldRow.detail(of: entry))
                            .font(.topsetFootnote).monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHint(isOpen ? "Folds the exercise" : "Opens the exercise")
            trailing
        }
        .padding(.leading, Space.s1)
        .contextMenu { menu }
        .draggable(LiftDrag.block(exercise.id))
    }

    /// ⋯ while open; folded, the done check or a chevron. One fixed square,
    /// so the name beside it never moves when they swap.
    private var trailing: some View {
        ZStack {
            if isOpen {
                Menu {
                    menu
                } label: {
                    Image(glyph: "ellipsis")
                        .font(.callout.weight(.bold))
                        .foregroundStyle(Palette.ink2)
                        .frame(width: 32, height: 32)
                        .background(Palette.fillControl, in: .circle)
                        .frame(width: HitTarget.min, height: HitTarget.min)
                        .contentShape(.rect)
                }
                .accessibilityLabel("Options for \(exercise.name)")
                .motionTransition(.fade)
            } else if entry.isDone {
                Image(glyph: "checkmark")
                    .font(.footnote.weight(.heavy))
                    .foregroundStyle(Palette.onAccent)
                    .frame(width: 32, height: 32)
                    .background(Palette.accent, in: .rect(cornerRadius: Radius.xs))
                    .accessibilityLabel("Done")
                    .motionTransition(.fade)
            } else {
                Image(glyph: "chevron.down")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Palette.ink3)
                    .accessibilityHidden(true)
                    .motionTransition(.fade)
            }
        }
        .frame(width: HitTarget.min, height: HitTarget.min)
    }

    /// "3 × 8–10 @ 8 · rest 2:00"; in a superset, without the rest, which
    /// comes after the round.
    static func planLine(_ exercise: WorkoutExercise) -> String {
        let rpe = exercise.rpeRange.map(Self.rpeText) ?? ""
        guard exercise.superset == nil else { return "\(exercise.planText)\(rpe)" }
        let rest = PlanText.rest(Catalog.defaultRest(exercise.exerciseID))
        return "\(exercise.planText)\(rpe) · rest \(rest)"
    }

    /// " @ 8", or " @ 7–8".
    private static func rpeText(_ range: Bounds) -> String {
        let high = decimalText(range.max)
        return range.min == range.max ? " @ \(high)" : " @ \(decimalText(range.min))–\(high)"
    }
}
