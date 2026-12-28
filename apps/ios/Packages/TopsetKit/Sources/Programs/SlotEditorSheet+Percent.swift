import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Where a lift's weight comes from: reps and effort, a set weight, or a
/// percent of the lifter's max.
extension SlotEditorSheet {
    enum WeightSource: CaseIterable, Hashable {
        case effort, set, percent

        init(_ target: LoadTarget) {
            switch target {
            case .load: self = .set
            case .percentOfE1RM: self = .percent
            case .rpe, .bodyweight, .time, .distance, .assisted: self = .effort
            }
        }
    }

    /// What a percent starts at: about 6 reps' worth.
    static let startingPercent = 80.0
    static let percents = 40.0...100.0

    /// Lifts done for reps with their weight on a bar, a machine or in the hands.
    var picksSource: Bool { takesLoad && draft.reps != nil && !isBodyweight && !isAssisted }

    @ViewBuilder var loadRows: some View {
        if picksSource {
            Picker("Weight", selection: source) {
                Text(effortSource).tag(WeightSource.effort)
                Text("A set weight").tag(WeightSource.set)
                Text("Percent of max").tag(WeightSource.percent)
            }
            .tint(Palette.ink2)
        } else if takesLoad, edit.weekStartLb == nil || hasLoad.wrappedValue {
            Toggle(loadToggleTitle, isOn: hasLoad).tint(Palette.accent)
        }
        if let percent = draft.target.percent {
            NumberField(
                "Percent", value: pct, unit: "%", in: Self.percents)
            maxField(percent.maxLb)
            lastSetToggle
        } else if takesLoad, hasLoad.wrappedValue, edit.weekStartLb == nil {
            NumberField(
                loadFieldTitle, value: load, unit: WeightUnit.current.symbol,
                scale: WeightUnit.current.fromPounds(1),
                in: 0...1500)
        }
        weekWeight
    }

    func maxField(_ now: Double?) -> some View {
        NumberField(
            "Your max", value: typedMax(now), unit: WeightUnit.current.symbol,
            scale: WeightUnit.current.fromPounds(1), in: 0...1500)
    }

    var lastSetToggle: some View {
        Toggle("Last set as many as you can", isOn: $edit.draft.amrapLast).tint(Palette.accent)
    }

    private var effortSource: LocalizedStringKey {
        EffortScale.current == .rpe ? "By reps and RPE" : "By reps left"
    }

    private var source: Binding<WeightSource> {
        Binding(
            get: { WeightSource(draft.target) },
            set: { draft = Self.weighed(draft, by: $0, was: original, maxLb: maxLb) })
    }

    /// The slot with its weight from `source`, as it was when it already came from there.
    static func weighed(
        _ slot: Prescription, by source: WeightSource, was original: Prescription, maxLb: Double?
    ) -> Prescription {
        guard source != WeightSource(slot.target) else { return slot }
        var next = slot
        // As many as you can goes with the percent that asked for it.
        next.amrapLast = original.amrapLast && source == WeightSource(original.target)
        if source == WeightSource(original.target) {
            next.target = original.target
            return next
        }
        switch source {
        case .effort: next.target = .rpe
        case .set:
            let unit = WeightUnit.current
            next.target = .load(
                lb: Loads.snap(
                    unit.bars[0], loadingType: Catalog.exercise(slot.exerciseID)?.loadingType ?? .barbell,
                    gym: unit.standardGym))
        case .percent: next.target = .percentOfE1RM(startingPercent, maxLb: maxLb)
        }
        if source == .effort, next.rpe == nil { next.rpe = WireRange(min: 8, max: 8) }
        return next
    }

    private var pct: Binding<Double> {
        Binding(
            get: { draft.target.percent?.pct ?? Self.startingPercent },
            set: { draft.target = .percentOfE1RM($0, maxLb: draft.target.percent?.maxLb) })
    }

    /// Nothing typed is no max yet, which the first workout finds.
    private func typedMax(_ now: Double?) -> Binding<Double> {
        Binding(
            get: { now ?? 0 },
            set: { typed in
                draft.target = .percentOfE1RM(
                    draft.target.percent?.pct ?? Self.startingPercent, maxLb: typed > 0 ? typed : nil)
            })
    }

    /// "265 lb with your max of 315.", or what the first workout does without one.
    private var percentNote: String? {
        guard let percent = draft.target.percent, let exercise else { return nil }
        guard let maxLb = percent.maxLb else { return MaxText.firstWorkout }
        let load = ProgramSpec.load(
            pct: percent.pct, maxLb: maxLb, exercise: exercise, gym: Profile(context: context).gym)
        return MaxText.note(loadLb: load, maxLb: maxLb)
    }

    /// What the last section says under it: the weight a percent makes, and what saving does.
    var note: String? {
        let lines = [percentNote, savingNote].compactMap(\.self)
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    /// What ✓ does when it asks nothing.
    var savingNote: String? {
        if edit.thisWeek == nil { return edit.fromNowOn == nil ? nil : changeNote }
        return edit.fromNowOn == nil
            ? String(localized: "After this week, the weight goes by what you lift.") : nil
    }

    /// What set 1 lifts: the weight or percent set here, else the lifter's next one. Nil with none yet.
    var topLb: Double? {
        if edit.weekStartLb != nil, let typed = edit.weekLb { return typed }
        guard let percent = draft.target.percent else { return draft.target.loadLb ?? nextLb }
        guard let maxLb = percent.maxLb, let exercise else { return nil }
        return ProgramSpec.load(pct: percent.pct, maxLb: maxLb, exercise: exercise, gym: Profile(context: context).gym)
    }

    /// Read once as the sheet opens, so picking a percent shows its weight at once.
    func findMax() {
        nextLb = ExerciseStatsQuery.stats(for: draft.exerciseID, in: context)?.nextLoadLb
        maxLb = draft.target.percent?.maxLb ?? LifterMax.recent(draft.exerciseID, in: context)
    }
}
