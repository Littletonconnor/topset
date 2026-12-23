import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Setup's first skippable step: which days they train, how long a workout
/// runs, and anything to work around. Build it for me and their AI plan around all three.
struct YourWeekScreen: View {
    let athlete: Athlete
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var form: YourWeekForm

    init(athlete: Athlete, onDone: @escaping () -> Void) {
        self.athlete = athlete
        self.onDone = onDone
        _form = State(initialValue: YourWeekForm(days: athlete.trainingDays, minutes: athlete.sessionMinutes))
    }

    var body: some View {
        SetupScaffold(
            title: "Your week",
            subtitle: "Your program is planned around this.",
            scene: "back-squat",
            primary: "Continue",
            onSkip: onDone,
            onPrimary: save
        ) {
            Section {
                ToggleStrip(
                    items: Weekday.allCases, selected: form.days,
                    letter: { String($0.short.prefix(1)) }, name: { $0.name }
                ) { form.days = $0 }
                .inFixedShape()
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } header: {
                SectionLabel("Training days")
            } footer: {
                Text(verbatim: form.daysText)
            }
            Section(label: "Time per workout") {
                Picker("Time per workout", selection: $form.minutes) {
                    ForEach(YourWeekForm.minuteChoices, id: \.self) { minutes in
                        Text(verbatim: "\(minutes) min").tag(Optional(minutes))
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section {
                TextField("Injuries or limits", text: $form.limit, prompt: Text("Left shoulder, no overhead pressing"))
                    .submitLabel(.done)
            } header: {
                SectionLabel("Anything to work around?")
            } footer: {
                Text("Optional. Your program avoids lifts that load it.")
            }
        }
        .cue(.selection, trigger: form.minutes)
    }

    private func save() {
        athlete.trainingDays = form.days
        athlete.sessionMinutes = form.minutes
        let profile = Profile(context: context)
        if let limit = TrainingLimit.parse(form.limit) {
            profile.save(limit, for: athlete)
        }
        profile.save()
        onDone()
    }
}
