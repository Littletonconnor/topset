import DesignSystem
import Store
import SwiftUI
import Training

/// A lift's warm-ups, from the Warm-up pill: each set of the ramp to today's
/// working weight with what to load on the bar, and a switch for warming up
/// this lift at all. Change a warm-up's numbers in the table, like any set.
struct WarmUpSheet: View {
    let exercise: WorkoutExercise
    /// True when turning warm-ups on would add a set now. A working weight
    /// that is just the bar, for one, needs none.
    let canAdd: () -> Bool
    let onChange: (_ on: Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    /// Why the switch can't turn on, or nil when it can. Worked out when the
    /// sheet opens and after each flip, never while drawing.
    @State private var blocked: LocalizedStringKey?

    private static let footer: LocalizedStringKey =
        "Warm-ups are logged and show in History. Sets per muscle and progression count working sets only."

    private var warmUps: [WorkoutSet] { exercise.orderedSets.filter { $0.type == .warmup } }
    private var isBarbell: Bool { Catalog.exercise(exercise.exerciseID)?.usesStraightBar == true }

    var body: some View {
        NavigationStack {
            Form {
                SceneSection(
                    SceneCard(
                        exercise.exerciseID, title: Text(verbatim: exercise.name),
                        detail: Text("Build up to your first set."), size: .strip))
                if !warmUps.isEmpty {
                    Section {
                        ForEach(warmUps) { set in row(set) }
                    } footer: {
                        Text(rampLine)
                    }
                }
                Section {
                    Toggle(isOn: Binding(get: { isOn }, set: { on in flip(on) })) {
                        Text("Warm up this lift")
                        Text(blocked ?? "Fewer after a lift that worked the same muscles")
                    }
                    .disabled(blocked != nil)
                } footer: {
                    Text(Self.footer)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Warm-up")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear(perform: refresh)
    }

    /// On while warm-ups not yet logged are waiting.
    private var isOn: Bool { warmUps.contains { !$0.isLogged } }

    private func flip(_ on: Bool) {
        onChange(on)
        refresh()
    }

    private func refresh() {
        blocked = isOn || canAdd() ? nil : unavailableLine
    }

    private func row(_ set: WorkoutSet) -> some View {
        HStack(spacing: Space.s3) {
            Text(verbatim: "W")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.ink2)
                .frame(width: 30, height: 30)
                .overlay { Circle().strokeBorder(Palette.fillControlStrong, lineWidth: 1.5) }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: WorkoutProgress.figure(of: set))
                    .font(.topsetHeadline).monospacedDigit()
                if isBarbell, let load = set.loadLb, let hint = PlateMath.hint(loadLb: load) {
                    Text(verbatim: hint).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            Spacer(minLength: 0)
            if set.isLogged {
                Image(systemName: "checkmark").font(.footnote.weight(.bold)).foregroundStyle(Palette.accentText)
                    .accessibilityLabel("Logged")
            }
        }
    }

    /// Why the switch is off and can't turn on, and what to do instead.
    private var unavailableLine: LocalizedStringKey {
        if !warmUps.isEmpty { return "Warm-ups done. Your first working set is next." }
        guard exercise.orderedSets.first(where: { $0.type.isWork })?.loadLb != nil else {
            return "Enter today's weight to get a ramp up to it"
        }
        if isWarm { return "Earlier lifts today already warmed up these muscles" }
        return "Start straight in with your first working set"
    }

    /// Earlier lifts today worked every main muscle of this one.
    private var isWarm: Bool {
        guard let catalog = Catalog.exercise(exercise.exerciseID) else { return false }
        let earlier = (exercise.workout?.orderedExercises ?? [])
            .prefix { $0.id != exercise.id }
            .compactMap { Catalog.exercise($0.exerciseID) }
        return WarmUpPlan.isWarm(catalog, after: Array(earlier))
    }

    /// "Ramps to 115 lb in 4 sets."
    private var rampLine: String {
        guard let working = exercise.orderedSets.first(where: { $0.type.isWork })?.loadLb else { return "" }
        let count = warmUps.count
        return count == 1
            ? String(localized: "One set before \(loadLabel(working)).")
            : String(localized: "Ramps to \(loadLabel(working)) in \(count) sets.")
    }
}
