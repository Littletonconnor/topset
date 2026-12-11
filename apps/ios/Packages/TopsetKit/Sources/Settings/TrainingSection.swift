import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Rest timers and the RPE prompt: how the live workout behaves.
struct TrainingSection: View {
    @Bindable var athlete: Athlete
    @Environment(\.modelContext) private var context

    var body: some View {
        Section {
            Stepper(value: $athlete.restCompoundSeconds, in: RestTimes.range, step: RestTimes.step) {
                LabeledContent("Rest, compound lifts", value: RestTimes.text(athlete.restCompoundSeconds))
            }
            Stepper(value: $athlete.restIsolationSeconds, in: RestTimes.range, step: RestTimes.step) {
                LabeledContent("Rest, isolation lifts", value: RestTimes.text(athlete.restIsolationSeconds))
            }
            Toggle("Ask for RPE after each set", isOn: asksForRPE)
        } header: {
            Text("Training")
        } footer: {
            Text("RPE is how hard a set felt: 10 means nothing left, 8 means two more reps. Never asked on warm-ups.")
        }
        .onChange(of: athlete.restCompoundSeconds) { save() }
        .onChange(of: athlete.restIsolationSeconds) { save() }
    }

    private var asksForRPE: Binding<Bool> {
        Binding(
            get: { athlete.rpePrompt == .working },
            set: {
                athlete.rpePrompt = $0 ? .working : .never
                save()
            }
        )
    }

    private func save() {
        Profile(context: context).save()
    }
}

/// Rest timer bounds and how they read: "2:30".
enum RestTimes {
    static let range = 30...600
    static let step = 15

    static func text(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
