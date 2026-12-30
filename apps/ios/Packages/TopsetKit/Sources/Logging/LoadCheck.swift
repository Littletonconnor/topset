import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Under a set whose weight looks mistyped: "1,850 lb? Last time 185 lb.", then Fix, which opens the weight on
/// the keypad, and It's right. The set is logged either way; its weight counts once one of them is tapped.
struct LoadCheck: View {
    let set: WorkoutSet
    let fix: () -> Void
    let confirm: () -> Void

    @Query private var stats: [ExerciseStats]

    /// What the page scrolls to when it asks about a set.
    static func place(_ id: WorkoutSet.ID) -> String { "load-check-\(id)" }

    init(set: WorkoutSet, fix: @escaping () -> Void, confirm: @escaping () -> Void) {
        self.set = set
        self.fix = fix
        self.confirm = confirm
        let exerciseID = set.exercise?.exerciseID ?? ""
        _stats = Query(FetchDescriptor<ExerciseStats>(predicate: #Predicate { $0.exerciseID == exerciseID }))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            LoadQuestion(set: set, sets: set.exercise?.sets ?? [], lastSets: stats.first?.lastSets ?? [])
            HStack(spacing: Space.s6) {
                button("Fix", action: fix)
                button("It's right", action: confirm)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func button(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.topsetBody.weight(.semibold)).foregroundStyle(.tint)
                .frame(minHeight: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// "1,850 lb? Last time 185 lb."
struct LoadQuestion: View {
    let set: WorkoutSet
    /// The lift's sets that day.
    let sets: [WorkoutSet]
    var lastSets: [SetInput] = []

    var body: some View {
        Text(verbatim: Self.text(set, among: sets, lastSets: lastSets))
            .font(.topsetCallout).monospacedDigit()
            .foregroundStyle(Palette.attention)
            .fixedSize(horizontal: false, vertical: true)
    }

    static func text(_ set: WorkoutSet, among sets: [WorkoutSet], lastSets: [SetInput]) -> String {
        let asked = loadLabel(set.loadLb ?? 0)
        guard let usual = set.usualLoad(among: sets, lastSets: lastSets) else { return String(localized: "\(asked)?") }
        let before = loadLabel(usual.loadLb)
        return usual.isToday
            ? String(localized: "\(asked)? Your other sets are at \(before).")
            : String(localized: "\(asked)? Last time \(before).")
    }
}
