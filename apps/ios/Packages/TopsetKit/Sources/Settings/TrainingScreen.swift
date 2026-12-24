import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// You › Weights, rest and effort: how weights go up and by how much, rest timers, when to
/// ask for RPE, and how the live workout behaves. Weight steps come from the
/// default gym's plates and dumbbells; Set my own shows the four pickers.
struct TrainingScreen: View {
    let athlete: Athlete
    @Bindable var preferences: Preferences

    @Environment(\.modelContext) private var context
    /// Set my own switched on while the steps still match the gym's.
    @State private var settingOwn = false

    var body: some View {
        Form {
            SceneSection(
                SceneCard(
                    "barbell-bench-press", title: Text(verbatim: preferences.progression.title),
                    detail: Text("Rest \(RestTimes.text(preferences.restCompoundSeconds)) on big lifts")))
            progressionSection
            stepsSection
            Section {
                restPicker("Compound lifts", selection: $preferences.restCompoundSeconds)
                restPicker("Accessories", selection: $preferences.restAccessorySeconds)
            } header: {
                SectionLabel("Rest timer")
            } footer: {
                Text("Compound lifts are squats, hinges, presses, pulls and rows. Programs can set their own rest.")
            }
            rpeSection
            Section(label: "Workouts") {
                Toggle("Fill in warm-up sets", isOn: $preferences.suggestWarmups)
                Toggle("Start timer when I log a set", isOn: $preferences.restAutostart)
                Toggle("Sound when rest ends", isOn: $preferences.notifyRestDone)
                Toggle("Keep screen awake in a workout", isOn: $preferences.keepAwake)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Weights, rest and effort")
        .navigationBarTitleDisplayMode(.inline)
        .cue(.selection, trigger: preferences.progression)
        .onChange(of: preferences.restCompoundSeconds) { save() }
        .onChange(of: preferences.restAccessorySeconds) { save() }
        .onChange(of: preferences.restAutostart) { save() }
        .onChange(of: preferences.notifyRestDone) { save() }
        .onChange(of: preferences.steps) { save() }
        .onChange(of: preferences.keepAwake) { save() }
        .onChange(of: preferences.suggestWarmups) { save() }
    }

    private var stepsSection: some View {
        Section {
            Toggle("Set my own steps", isOn: ownSteps)
            if ownSteps.wrappedValue {
                stepPicker("Barbell", selection: $preferences.stepBarbellLb)
                stepPicker("Dumbbells", selection: $preferences.stepDumbbellLb)
                stepPicker("Machines", selection: $preferences.stepMachineLb)
                stepPicker("Cables", selection: $preferences.stepCableLb)
            }
        } header: {
            SectionLabel("Weight step")
        } footer: {
            if !ownSteps.wrappedValue {
                let steps = preferences.steps
                Text(
                    "From your gym: \(loadLabel(steps.barbell)) on a bar, \(loadLabel(steps.dumbbell)) on dumbbells, \(loadLabel(steps.machine)) on machines and cables."
                )
            }
        }
    }

    /// What the default gym's plates and dumbbells give.
    private var gymSteps: LoadSteps {
        preferences.units.steps(for: athlete.defaultGym?.input ?? preferences.units.standardGym)
    }

    /// On while the lifter sets their own; off puts the gym's steps back.
    private var ownSteps: Binding<Bool> {
        Binding(
            get: { settingOwn || preferences.steps != gymSteps },
            set: { own in
                settingOwn = own
                if !own { Profile(context: context).useGymSteps(for: athlete) }
            }
        )
    }

    private var rpeTitle: LocalizedStringKey {
        EffortScale.current == .rpe ? "Ask for RPE" : "Ask for reps left"
    }

    private var rpeSection: some View {
        Section {
            Picker(rpeTitle, selection: rpePrompt) {
                ForEach(Preferences.RPEPrompt.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        } header: {
            InfoHeader(rpeTitle, topic: .rpe)
        } footer: {
            Text("Optional, and never asked on warm-ups.")
        }
    }

    private var progressionSection: some View {
        Section {
            ForEach(PlanProgression.Kind.allCases, id: \.self) { kind in
                ChoiceRow(kind.title, detail: kind.detail, isSelected: preferences.progression == kind) {
                    preferences.progression = kind
                    save()
                }
            }
        } header: {
            InfoHeader("How weights go up", topic: .progression)
        } footer: {
            Text("Each program can choose its own.")
        }
    }

    private var rpePrompt: Binding<Preferences.RPEPrompt> {
        Binding(
            get: { preferences.rpePrompt },
            set: {
                preferences.rpePrompt = $0
                save()
            }
        )
    }

    private func restPicker(_ title: LocalizedStringKey, selection: Binding<Int>) -> some View {
        Picker(title, selection: selection) {
            ForEach(RestTimes.choices, id: \.self) {
                Text(verbatim: RestTimes.text($0)).monospacedDigit().tag($0)
            }
        }
        .tint(Palette.ink2)
    }

    private func stepPicker(_ title: LocalizedStringKey, selection: Binding<Double>) -> some View {
        Picker(title, selection: selection) {
            ForEach(WeightUnit.current.loadSteps, id: \.self) { Text(verbatim: loadLabel($0)).tag($0) }
        }
        .tint(Palette.ink2)
    }

    private func save() {
        Profile(context: context).save()
    }
}

/// Rest timer bounds and how they read: "2:30". Also the weight steps offered.
enum RestTimes {
    static let range = 30...600
    static let step = 15
    static let choices = Array(stride(from: range.lowerBound, through: range.upperBound, by: step))

    static func text(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
