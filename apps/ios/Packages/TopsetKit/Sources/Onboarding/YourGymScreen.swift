import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Setup's gym step: where they train, what it has, and what it can load, so
/// exercises, plate math and suggested weights match the room they are in.
struct YourGymScreen: View {
    let athlete: Athlete
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var form: YourGymForm

    init(athlete: Athlete, onDone: @escaping () -> Void) {
        self.athlete = athlete
        self.onDone = onDone
        _form = State(initialValue: YourGymForm(gym: athlete.defaultGym))
    }

    var body: some View {
        SetupScaffold(
            title: "Your gym",
            subtitle: "Exercises and plate math match what you can load.",
            primary: "Continue",
            footnote: "Suggested weights round to what you can load.",
            onSkip: onDone,
            onPrimary: save
        ) {
            Section(label: "Where do you train?") {
                Picker("Where do you train?", selection: $form.place) {
                    ForEach(YourGymForm.Place.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section(label: "What you have") {
                GearGrid(
                    GymKit.allCases, metric: WeightUnit.current == .kilograms, title: { $0.title },
                    isOn: { $0.isOn(in: form.equipment) }, onTap: { form.toggle($0) }
                )
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section {
                Picker("Bar", selection: $form.barLb) {
                    ForEach(YourGymForm.bars, id: \.self) { Text(verbatim: loadLabel($0)).tag($0) }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Plates").foregroundStyle(Palette.ink)
                    PlatePicker(
                        plates: YourGymForm.plates.map { plate in
                            .init(
                                loadLb: plate, stamped: WeightUnit.current.stamped(plate),
                                name: String(localized: "\(loadLabel(plate)) plates"))
                        }, selected: form.plates,
                        metric: WeightUnit.current == .kilograms
                    ) { plates in form.plates = plates }
                }
                .padding(.vertical, Space.s1)
                NumberField(
                    "Heaviest dumbbell", value: $form.dumbbellMaxLb, unit: WeightUnit.current.symbol,
                    scale: WeightUnit.current.fromPounds(1), in: 10...250)
            } header: {
                SectionLabel("Weights")
            }
        }
        .onChange(of: form.place) { _, place in form.apply(place) }
    }

    private func save() {
        let profile = Profile(context: context)
        let stepsFollow = profile.stepsFollowGym(athlete)
        profile.setGyms(commercial: form.place != .home, home: form.place != .commercial, for: athlete)
        form.write(to: profile.defaultGym(of: athlete))
        if stepsFollow { profile.useGymSteps(for: athlete) }
        profile.save()
        onDone()
    }
}
