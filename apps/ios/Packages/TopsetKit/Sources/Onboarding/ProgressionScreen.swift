import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Setup's progression step: the rule that suggests next time's weight, with
/// a worked example, and when to ask for RPE.
struct ProgressionScreen: View {
    let athlete: Athlete
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var progression: PlanProgression.Kind
    @State private var rpePrompt: Preferences.RPEPrompt

    init(athlete: Athlete, onDone: @escaping () -> Void) {
        self.athlete = athlete
        self.onDone = onDone
        _progression = State(initialValue: athlete.preferences?.progression ?? .double)
        _rpePrompt = State(initialValue: athlete.preferences?.rpePrompt ?? .working)
    }

    var body: some View {
        SetupScaffold(
            title: "How weights go up",
            subtitle: "Topset suggests next time's weight after every workout. Pick the rule.",
            scene: "deadlift",
            primary: "Continue",
            footnote: "Change it any time in You › Training. Each program can choose its own.",
            onSkip: onDone,
            onPrimary: save
        ) {
            Section {
                ForEach(PlanProgression.Kind.allCases, id: \.self) { kind in
                    ChoiceRow(
                        kind.title, detail: kind.detail, badge: kind == .double ? "Default" : nil,
                        isSelected: progression == kind
                    ) { progression = kind }
                }
            } footer: {
                Text(example)
            }
            Section {
                Picker("Ask for RPE", selection: $rpePrompt) {
                    ForEach(Preferences.RPEPrompt.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } header: {
                InfoHeader("Ask for RPE", topic: .rpe)
            } footer: {
                Text("Optional, and never asked on warm-ups.")
            }
        }
        .cue(.selection, trigger: progression)
        .cue(.selection, trigger: rpePrompt)
    }

    /// The worked example under the rules, for the one picked.
    private var example: LocalizedStringKey {
        let kilograms = WeightUnit.current == .kilograms
        let start = kilograms ? "26" : "60"
        let next = kilograms ? "28" : "65"
        return switch progression {
        case .double:
            "Incline dumbbell press, 3 × 8–12: \(start) × 12, 12, 12 today, so next time is \(next) × 8."
        case .fixed: "Incline dumbbell press, 3 × 8–12: \(start) × 12, 12, 12 today, and next time is \(start) again."
        case .ai:
            "Loads hold until your AI sends its weekly update. After \(aiFallbackDays) days without one, double progression takes over."
        }
    }

    private func save() {
        let profile = Profile(context: context)
        let preferences = profile.preferences(of: athlete)
        preferences.progression = progression
        preferences.rpePrompt = rpePrompt
        profile.save()
        onDone()
    }
}
