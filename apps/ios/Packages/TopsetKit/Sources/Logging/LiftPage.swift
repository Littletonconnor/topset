import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The lift you're on, filling the live workout under the strip: its name
/// and where you are ("Set 2 of 3 · 3 × 6–8 @ 8 · rest 2:30"), a row of
/// pills for what you reach for mid-set (Ask your AI, History, Warm-up,
/// Swap, Note), then the cue and the table of sets, warm-ups first, each
/// beside the same set last time. The ⋯ beside the name holds the rest of
/// the lift's menu. Under the place line, a lift still finding its weight
/// says so, and the target's reason ("Hit 8, 8, 8. Adding 5 lb.") says why
/// today's load is what it is.
struct LiftPage: View {
    let entry: WorkoutProgress.Entry
    let showsLastTime: Bool
    /// Where Topset stands on the lift; nil when it isn't known yet.
    var calibration: CalibrationState?
    let menu: ExerciseMenu
    let pills: Pills
    let actions: Actions
    /// The note pinned to this exercise, shown under the name every workout; tap to edit.
    var pinned: Pinned?

    struct Pinned {
        let text: String
        let edit: () -> Void
    }

    /// What the card can ask the workout for.
    struct Actions {
        let check: (WorkoutSet) -> Void
        let edit: (WorkoutSet, SetEntry.Field) -> Void
        let setOptions: (WorkoutSet) -> Void
        /// Swipe left on a set.
        let delete: (WorkoutSet) -> Void
        let addSet: () -> Void
        /// The set whose RPE is still to ask, and how to record it.
        let asksRPE: WorkoutSet?
        let rate: (Double) -> Void
        /// The hold timer, while it runs on one of the page's sets.
        var hold: HoldTimer?
    }

    /// The pills under the name. Ask your AI shows only on a program day.
    struct Pills {
        let ask: (() -> Void)?
        let history: () -> Void
        let warmUp: () -> Void
        let swap: () -> Void
        let note: () -> Void
        let canSwap: Bool
        /// Whether the lift takes a weight, so warm-ups make sense.
        let warmsUp: Bool
    }

    var exercise: WorkoutExercise { entry.exercise }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            header
            pillRow
            ExerciseSets(exercise: exercise, showsLastTime: showsLastTime, actions: actions)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.topsetTitle1)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: Self.placeLine(entry))
                    .font(.topsetCallout).monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .lineLimit(1).minimumScaleFactor(0.85)
                if let finding = calibration.flatMap(WorkoutSummaryText.calibration) {
                    Badge(verbatim: finding).padding(.top, Space.s1)
                }
                if let reason = exercise.targetReason {
                    Text(verbatim: reason)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Space.s1)
                }
                if let pinned { pinnedLine(pinned) }
            }
            Spacer(minLength: 0)
            MoreMenu("More for \(exercise.name)", placement: .inline) { menu }
        }
        .padding(.leading, Space.s1)
    }

    /// "Hooks on 9. Close grip." in grey with a pin, under the place line.
    private func pinnedLine(_ pinned: Pinned) -> some View {
        Button(action: pinned.edit) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Image(glyph: "pin").font(.topsetFootnote).foregroundStyle(Palette.ink3)
                Text(verbatim: pinned.text).multilineTextAlignment(.leading).lineLimit(2)
            }
            .font(.topsetCallout)
            .foregroundStyle(Palette.ink2)
            .padding(.top, Space.s1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Note for every workout: \(pinned.text)"))
        .accessibilityHint(Text("Edit note"))
    }

    private var pillRow: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Space.s2) {
                if let ask = pills.ask {
                    Button(action: ask) {
                        Image(glyph: "sparkles").foregroundStyle(Palette.accentText)
                    }
                    .buttonStyle(.pill)
                    .accessibilityLabel("Ask your AI about \(exercise.name)")
                }
                Button("History", glyph: "chart.line.uptrend.xyaxis", action: pills.history).buttonStyle(.pill)
                if pills.warmsUp {
                    Button(action: pills.warmUp) {
                        Label {
                            Text("Warm-up\(Text(verbatim: warmUpCount).foregroundStyle(Palette.ink2))")
                        } icon: {
                            Image(glyph: "flame")
                        }
                    }
                    .buttonStyle(.pill)
                }
                Button("Swap", glyph: "arrow.left.arrow.right", action: pills.swap)
                    .buttonStyle(.pill)
                    .disabled(!pills.canSwap)
                Button(exercise.note == nil ? "Note" : "Edit note", glyph: "note.text", action: pills.note)
                    .buttonStyle(.pill)
            }
            .padding(.horizontal, Space.s4)
        }
        .scrollIndicators(.hidden)
        .padding(.horizontal, -Space.s4)
    }

    /// " 4" beside Warm-up, the warm-ups the lift has; empty with none.
    private var warmUpCount: String {
        let count = entry.sets.count(where: { $0.type == .warmup })
        return count == 0 ? "" : " \(count)"
    }

    /// "Set 2 of 3 · 3 × 6–8 @ 8 · rest 2:30"; "Warm-up · …" before the
    /// first working set; "Done · …" once every set is logged.
    static func placeLine(_ entry: WorkoutProgress.Entry) -> String {
        let plan = planLine(entry.exercise)
        guard let next = entry.next else {
            return entry.sets.isEmpty ? plan : String(localized: "Done · \(plan)")
        }
        guard next.type != .warmup else { return String(localized: "Warm-up · \(plan)") }
        let working = entry.sets.filter { $0.type != .warmup }
        let index = (working.firstIndex { $0.id == next.id } ?? 0) + 1
        return String(localized: "Set \(index) of \(working.count) · \(plan)")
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
