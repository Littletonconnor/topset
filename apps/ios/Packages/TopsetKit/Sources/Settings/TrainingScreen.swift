import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// You › Training: rest timers, when to ask for RPE, how weights go up and by
/// how much, and how the live workout behaves.
struct TrainingScreen: View {
    @Bindable var preferences: Preferences

    @Environment(\.modelContext) private var context

    init(athlete: Athlete) {
        preferences = athlete.preferences ?? Preferences()
    }

    var body: some View {
        Form {
            Section {
                Stepper(value: $preferences.restCompoundSeconds, in: RestTimes.range, step: RestTimes.step) {
                    LabeledContent("Compound lifts", value: RestTimes.text(preferences.restCompoundSeconds))
                }
                Stepper(value: $preferences.restAccessorySeconds, in: RestTimes.range, step: RestTimes.step) {
                    LabeledContent("Accessories", value: RestTimes.text(preferences.restAccessorySeconds))
                }
                Toggle("Start timer when I log a set", isOn: $preferences.restAutostart)
            } header: {
                Text("Rest timer")
            } footer: {
                Text("Compound lifts are squats, presses, pulls and rows. Programs can set their own rest.")
            }
            rpeSection
            progressionSection
            Section("Weight step") {
                stepPicker("Barbell", selection: $preferences.stepBarbellLb)
                stepPicker("Dumbbells", selection: $preferences.stepDumbbellLb)
                stepPicker("Machines", selection: $preferences.stepMachineLb)
                stepPicker("Cables", selection: $preferences.stepCableLb)
            }
            Section("Workouts") {
                Toggle("Show last time while logging", isOn: $preferences.showLastTime)
                Toggle("Keep screen awake in a workout", isOn: $preferences.keepAwake)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Training")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: preferences.progression)
        .onChange(of: preferences.restCompoundSeconds) { save() }
        .onChange(of: preferences.restAccessorySeconds) { save() }
        .onChange(of: preferences.restAutostart) { save() }
        .onChange(of: preferences.steps) { save() }
        .onChange(of: preferences.showLastTime) { save() }
        .onChange(of: preferences.keepAwake) { save() }
    }

    private var rpeSection: some View {
        Section {
            Picker("Ask for RPE", selection: rpePrompt) {
                ForEach(Preferences.RPEPrompt.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        } header: {
            Text("Ask for RPE")
        } footer: {
            Text(
                "RPE is how hard a set felt: 10 means nothing left, 8 means two more reps. Always optional, never asked on warm-ups."
            )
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
            Text("How weights go up")
        } footer: {
            Text(
                "The default for new programs and for workouts outside one. Each program can choose its own in Edit program."
            )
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

    private func stepPicker(_ title: LocalizedStringKey, selection: Binding<Double>) -> some View {
        Picker(title, selection: selection) {
            ForEach(RestTimes.loadSteps, id: \.self) { Text(verbatim: "\(poundsText($0)) lb").tag($0) }
        }
    }

    private func save() {
        Profile(context: context).save()
    }
}

/// Rest timer bounds and how they read: "2:30". Also the weight steps offered.
enum RestTimes {
    static let range = 30...600
    static let step = 15
    static let loadSteps: [Double] = [1.25, 2.5, 5, 10]

    static func text(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
