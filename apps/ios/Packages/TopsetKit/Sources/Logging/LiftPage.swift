import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The lift you're on, filling the live workout under the strip: its name
/// and where you are ("Set 2 of 3 · 3 × 6–8 @ 8 · rest 2:30"), then its
/// sets, warm-ups first: each folded to a line but the one you're on, which
/// opens into a card with big fields and the check. The ⋯ beside the name holds everything else: History, Warm-up,
/// Swap, Note, Ask your AI and the rest of the lift's menu. Why today's load
/// is what it is waits behind an ⓘ on the place line: whether Topset is still
/// finding the lift's weight, and the target's reason ("Hit 8, 8, 8. Adding
/// 5 lb."), so the page shows only what to lift next.
struct LiftPage: View {
    let entry: WorkoutProgress.Entry
    let showsLastTime: Bool
    /// Where Topset stands on the lift; nil when it isn't known yet.
    var calibration: CalibrationState?
    /// The lifter's bar and plates: a floor pull under their plate height goes on blocks.
    var gym: GymInput = .standard
    let menu: ExerciseMenu
    /// "Remove Bench Press?", on the ⋯ that asked, so iOS draws it from there.
    let removeDialog: RemoveExerciseDialog
    let actions: Actions
    /// The note pinned to this exercise, shown under the name every workout; tap to edit.
    var pinned: Pinned?
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showsWhy = false

    struct Pinned {
        let text: String
        let edit: () -> Void
    }

    /// What the page can ask the workout for.
    struct Actions {
        let sets: SetActions
        let addSet: () -> Void
        /// The set whose RPE is still to ask: its line shows a blue RPE button.
        let asksRPE: WorkoutSet?
        /// The set the keypad types into, and what it holds.
        let typing: SetTyping?
        /// True when a set takes an RPE: a working set, as Settings › Training asks.
        let takesRPE: (WorkoutSet) -> Bool
        /// The hold timer, while it runs on one of the page's sets.
        var hold: HoldTimer?
        /// The lift whose new-best band shows, for four seconds after its record set.
        var newBestBand: String?
    }

    var exercise: WorkoutExercise { entry.exercise }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            header
            ExerciseSets(
                exercise: exercise, showsLastTime: showsLastTime, isCalibrating: calibration != nil, actions: actions)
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
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: Self.placeLine(entry))
                        .font(.topsetCallout).monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                        .lineLimit(typeSize.isAccessibilitySize ? 3 : 1).minimumScaleFactor(0.85)
                    if let why = Self.why(calibration, reason: exercise.targetReason, onBlocks: onBlocks) {
                        whyButton(why)
                    }
                }
                if let pinned { pinnedLine(pinned) }
            }
            Spacer(minLength: 0)
            MoreMenu("More for \(exercise.name)", placement: .inline) { menu }
                .modifier(removeDialog)
        }
        .padding(.leading, Space.s1)
    }

    /// The ⓘ after the place line; a tap shows why today's load is what it is.
    private func whyButton(_ why: [String]) -> some View {
        Button {
            showsWhy = true
        } label: {
            Image(glyph: "info.circle")
                .font(.topsetCallout)
                .foregroundStyle(Palette.ink2)
                .frame(minWidth: HitTarget.min, minHeight: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.vertical, -Space.s3)
        .accessibilityLabel(Text("Why this weight"))
        .popover(isPresented: $showsWhy) {
            VStack(alignment: .leading, spacing: Space.s2) {
                ForEach(why, id: \.self) { line in
                    Text(verbatim: line).font(.topsetCallout).foregroundStyle(Palette.ink)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: 280, alignment: .leading)
            .padding(Space.s4)
            .presentationCompactAdaptation(.popover)
        }
    }

    /// What the ⓘ says, in order: "Finding its weight" or "Settling in" while
    /// Topset learns the lift, then the target's reason, then how to set up a
    /// floor pull lighter than plate height. Nil when there's nothing to say,
    /// and then the page shows no ⓘ.
    static func why(_ calibration: CalibrationState?, reason: String?, onBlocks: Bool = false) -> [String]? {
        let blocks =
            onBlocks ? String(localized: "Set the bar on blocks or stacked plates so it starts at mid-shin.") : nil
        let lines = [calibration.flatMap(WorkoutSummaryText.calibration), reason, blocks].compactMap(\.self)
        return lines.isEmpty ? nil : lines
    }

    /// A deadlift whose next working load sits under the lifter's plate
    /// height (135 lb, 60 kg in a standard gym): the bar has to be raised to
    /// start where full plates would.
    private var onBlocks: Bool {
        guard let lift = Catalog.exercise(exercise.exerciseID), lift.loadingType == .barbell,
            WarmUps.startsFromFloor(id: lift.id, movementPattern: lift.movementPattern ?? "", loadingType: .barbell),
            let load = entry.sets.first(where: { !$0.isLogged && $0.type != .warmup })?.loadLb ?? exercise.targetLoadLb
        else { return false }
        return WarmUps.onBlocks(loadLb: load, fromFloor: true, gym: gym)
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
