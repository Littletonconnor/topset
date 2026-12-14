import DesignSystem
import Store
import SwiftUI
import Training

/// A lift's warm-ups, from the Warm-up pill: each set of the ramp to today's
/// working weight with what to load on the bar, and a switch for warming up
/// this lift at all. Change a warm-up's numbers in the table, like any set.
struct WarmUpSheet: View {
    let exercise: WorkoutExercise
    let onChange: (_ on: Bool) -> Void

    @Environment(\.dismiss) private var dismiss

    private static let footer: LocalizedStringKey =
        "Warm-ups are logged and show in History. Sets per muscle and progression count working sets only."

    private var warmUps: [WorkoutSet] { exercise.orderedSets.filter { $0.type == .warmup } }
    private var isBarbell: Bool { Catalog.exercise(exercise.exerciseID)?.loadingType == .barbell }

    var body: some View {
        NavigationStack {
            Form {
                if !warmUps.isEmpty {
                    Section {
                        ForEach(warmUps) { set in row(set) }
                    } footer: {
                        Text(rampLine)
                    }
                }
                Section {
                    Toggle(isOn: Binding(get: { !warmUps.isEmpty }, set: { on in onChange(on) })) {
                        Text("Warm up this lift")
                        Text("Fewer after a lift that worked the same muscles")
                    }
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
                    Button("Done", role: .confirm) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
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
                Image(glyph: "checkmark").font(.footnote.weight(.heavy)).foregroundStyle(Palette.accentText)
                    .accessibilityLabel("Logged")
            }
        }
    }

    /// "Ramps to 115 lb in 4 sets."
    private var rampLine: String {
        guard let working = exercise.orderedSets.first(where: { $0.type != .warmup })?.loadLb else { return "" }
        let count = warmUps.count
        return count == 1
            ? String(localized: "One set before \(loadLabel(working)).")
            : String(localized: "Ramps to \(loadLabel(working)) in \(count) sets.")
    }
}
