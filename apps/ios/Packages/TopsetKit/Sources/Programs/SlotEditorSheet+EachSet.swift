import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// A weight for each set: a row per set with its percent or weight and its
/// reps, then where the weights come from.
extension SlotEditorSheet {
    /// What the Style picker offers: a set style, or a weight for each set.
    enum Style: Hashable {
        case scheme(Prescription.Scheme)
        case eachSet

        var name: String {
            switch self {
            case .scheme(let scheme): PlanText.styleName(scheme)
            case .eachSet: String(localized: "A weight for each set")
            }
        }
    }

    /// The styles a slot can take, a weight for each set after the other style whose sets differ.
    static func styles(for slot: Prescription, eachSet: Bool) -> [Style] {
        let schemes = styles(sets: slot.sets)
        let before = schemes.filter { $0 == .straight || $0 == .topBackoff }
        let after = schemes.filter { !before.contains($0) }
        return before.map(Style.scheme) + (eachSet ? [.eachSet] : []) + after.map(Style.scheme)
    }

    /// The slot in `style`, as it was when it already had a weight for each set.
    static func styled(_ slot: Prescription, _ style: Style, was original: Prescription, by each: EachSet)
        -> Prescription
    {
        switch style {
        case .scheme(let scheme):
            var next = styled(slot, scheme)
            next.rpe = slot.isSetBySet ? original.rpe : slot.rpe
            return next
        case .eachSet:
            return original.isSetBySet ? original : each.started(styled(slot, .straight))
        }
    }

    var style: Binding<Style> {
        Binding(
            get: { draft.isSetBySet ? .eachSet : .scheme(draft.scheme) },
            set: { draft = Self.styled(draft, $0, was: original, by: each) })
    }

    private var each: EachSet { EachSet(maxLb: maxLb, nextLb: nextLb, gym: Profile(context: context).gym) }

    var eachSetSection: some View {
        Section {
            EachSetHeader(isPercent: draft.target.percent != nil)
                .listRowSeparator(.hidden, edges: .bottom)
            eachSetRows
            if draft.bySet.count < EachSet.counts.upperBound {
                Button("Add set", systemImage: "plus", action: addSet)
            }
        } header: {
            SectionLabel("Sets")
        } footer: {
            Text(verbatim: PlanText.weeksNote(original) ?? eachSetNote)
        }
    }

    @ViewBuilder private var eachSetRows: some View {
        let each = each
        let last = draft.bySet.count - 1
        let onDelete: ((IndexSet) -> Void)? = draft.bySet.count > EachSet.counts.lowerBound ? { remove($0) } : nil
        ForEach(Array(draft.bySet.enumerated()), id: \.offset) { index, dose in
            EachSetRow(
                number: index + 1, dose: dose, weight: each.weight(of: dose, in: draft),
                pastReps: draft.amrapLast && index == last,
                onChange: { change(index, to: $0) })
        }
        .onDelete(perform: onDelete)
    }

    /// What moves the sets, or what the first workout does with no max yet.
    private var eachSetNote: String {
        guard let percent = draft.target.percent else {
            return String(localized: "Make every rep of the heaviest set and they all go up next time.")
        }
        return percent.maxLb == nil
            ? MaxText.firstWorkout : String(localized: "When your max goes up, every set goes up with it.")
    }

    var eachSetWeightSection: some View {
        Section {
            Picker("Weight", selection: byPercent) {
                Text("Percent of max").tag(true)
                Text("A set weight").tag(false)
            }
            .tint(Palette.ink2)
            if let percent = draft.target.percent { maxField(percent.maxLb) }
            lastSetToggle
            restPicker
        } header: {
            SectionLabel("Weight and rest")
        } footer: {
            if let savingNote { Text(verbatim: savingNote) }
        }
    }

    private var byPercent: Binding<Bool> {
        Binding(
            get: { draft.target.percent != nil },
            set: { draft = each.weighed(draft, byPercent: $0) })
    }

    private func change(_ index: Int, to dose: SetDose) {
        guard draft.bySet.indices.contains(index) else { return }
        var next = draft
        next.bySet[index] = dose
        draft = next.ledByHeaviest()
    }

    private func addSet() {
        guard let last = draft.bySet.last else { return }
        var next = draft
        next.bySet.append(last)
        draft = next.ledByHeaviest()
    }

    private func remove(_ offsets: IndexSet) {
        var next = draft
        next.bySet.remove(atOffsets: offsets)
        guard next.bySet.count >= EachSet.counts.lowerBound else { return }
        draft = next.ledByHeaviest()
    }
}
