import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Log a run or a walk: Run or Walk on top, then the distance typed straight in with the keypad already up, the
/// time typed like the set keypad's (4 5 1 8 is 45:18), and the mile time
/// worked out as each digit lands. Outside or on a treadmill, when it was, and
/// an optional average heart rate. Save writes to the phone and closes in the
/// same frame; it counts as a day trained, reaches Apple Health as a run or a
/// walk and syncs afterwards. Runs and walks other apps record come in from
/// Apple Health on their own, so this is for the ones nothing recorded.
public struct LogRunSheet: View {
    enum Field: Hashable { case distance, time, heartRate }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var walking = false
    @State private var treadmill = false
    @State private var distanceText = ""
    @State private var timeDigits = ""
    @State private var heartRateText = ""
    @State private var date = Date.now
    @FocusState private var focus: Field?
    /// Runs on the lifter's own scale: miles on pounds, kilometres on kilograms.
    private let scale = DistanceUnit.long
    let onSaved: (String) -> Void

    /// `onSaved` gets the new workout's id.
    public init(onSaved: @escaping (String) -> Void = { _ in }) {
        self.onSaved = onSaved
    }

    public var body: some View {
        NavigationStack {
            Form {
                scene
                Section {
                    VStack(spacing: Space.s2) {
                        Picker("Kind", selection: $walking) {
                            Text("Run").tag(false)
                            Text("Walk").tag(true)
                        }
                        Picker("Where", selection: $treadmill) {
                            Text("Outdoor").tag(false)
                            Text("Treadmill").tag(true)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                Section {
                    distanceRow
                    timeRow
                    DatePicker("When", selection: $date, in: ...Date.now)
                }
                Section { paceLine }
                    .listRowBackground(Color.clear)
                Section {
                    heartRateRow
                } footer: {
                    Text("Runs and walks your watch or app saves to Apple Health come in on their own.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle(walking ? "Log a walk" : "Log a run")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .onAppear { focus = .distance }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .close) { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(role: .confirm) {
                save()
            } label: {
                Image(systemName: "checkmark")
            }
            .accessibilityLabel(Text("Save"))
            .disabled(entry == nil)
        }
    }

    private var distanceRow: some View {
        LabeledContent {
            HStack(spacing: Space.s1) {
                TextField("Distance", text: $distanceText, prompt: Text(verbatim: "0"))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .focused($focus, equals: .distance)
                Text(verbatim: scale.symbol().rawValue).foregroundStyle(Palette.ink2)
            }
        } label: {
            Text("Distance")
        }
    }

    private var timeRow: some View {
        LabeledContent {
            TextField("Time", text: timeBinding, prompt: Text(verbatim: "0:00"))
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .focused($focus, equals: .time)
        } label: {
            Text("Time")
        }
    }

    private var heartRateRow: some View {
        LabeledContent {
            HStack(spacing: Space.s1) {
                TextField("Average heart rate", text: $heartRateText, prompt: Text("Optional"))
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .focused($focus, equals: .heartRate)
                if !heartRateText.isEmpty { Text(verbatim: "bpm").foregroundStyle(Palette.ink2) }
            }
        } label: {
            Text("Average heart rate")
        }
    }

    /// The mile (or km) time, worked out as the lifter types.
    private var paceLine: some View {
        VStack(spacing: Space.s1) {
            Text(verbatim: pace.map(timeText) ?? "–:––")
                .numberStyle(.hero)
                .foregroundStyle(pace == nil ? Palette.ink3 : Palette.ink)
                .contentTransition(.numericText())
            Text(RunUnit(.current) == .mi ? "per mile" : "per km").font(.topsetCallout).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    /// Digits fill m:ss from the right, the way the set keypad takes a time.
    private var timeBinding: Binding<String> {
        Binding(
            get: { TimeDigits.text(timeDigits) },
            set: { typed in
                let digits = typed.filter(\.isNumber).drop { $0 == "0" }
                timeDigits = String(digits.prefix(TimeDigits.maxDigits))
            })
    }

    private var metres: Double? {
        let typed = Double(distanceText.replacingOccurrences(of: ",", with: "."))
        return typed.flatMap { $0 > 0 && $0 < 1000 ? scale.metres(fromValue: $0) : nil }
    }

    private var seconds: Double? { TimeDigits.seconds(timeDigits).flatMap { $0 >= 1 ? $0 : nil } }

    private var pace: Double? {
        metres.flatMap { RunRecords.pace(metres: $0, seconds: seconds, unit: RunUnit(.current)) }
    }

    private var entry: RunEntry? {
        guard let metres, let seconds else { return nil }
        let bpm = Int(heartRateText).flatMap { (30...250).contains($0) ? $0 : nil }
        let detail = bpm.map { RunDetailRecord(avgBpm: $0, maxBpm: nil, elevationGainM: nil, splits: []) }
        // The run ends when it was logged for, so it never reaches past now.
        let start = min(date, .now).addingTimeInterval(-seconds)
        return RunEntry(
            exerciseID: RunExercises.logged(walking: walking, treadmill: treadmill), startedAt: start, metres: metres,
            seconds: seconds, detail: detail)
    }

    private func save() {
        guard let entry, let workout = WorkoutLog(context: context).logRun(entry) else { return }
        dismiss()
        onSaved(workout.id)
    }
}

extension LogRunSheet {
    /// The run or the walk, in the light of the hour it started.
    fileprivate var scene: some View {
        SceneSection(
            SceneCard(
                walking ? "walk" : "outdoor-run", title: Text("Every mile counts"), size: .strip,
                light: TrailLight(at: date)))
    }
}
