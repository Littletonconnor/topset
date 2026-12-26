import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Add past cardio: the kind done last, one tap from any other, then its time
/// typed like the set keypad's (4 5 0 0 is 45:00) and when it was. A run or a
/// walk has its distance first and the mile time worked out as each digit
/// lands; everything else needs only the time, with distance, average heart
/// rate and how hard it was for whoever knows them. Save writes to the phone
/// and closes in the same frame; it counts as a day trained, reaches Apple
/// Health and syncs afterwards. Cardio other apps record comes in from Apple
/// Health on its own, so this is for what nothing recorded.
public struct AddCardioSheet: View {
    enum Field: Hashable { case distance, time, heartRate }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var kind: CardioActivity
    @State private var picking = false
    @State private var distanceText = ""
    /// The time as the field shows it, "42:10".
    @State private var timeTyped = ""
    @State private var heartRateText = ""
    @State private var effort: String?
    @State private var date = Date.now
    @FocusState private var focus: Field?
    private let memory: CardioMemory
    private let onSaved: (String) -> Void

    /// `onSaved` gets the new workout's id.
    public init(memory: CardioMemory = CardioMemory(), onSaved: @escaping (String) -> Void = { _ in }) {
        self.memory = memory
        self.onSaved = onSaved
        _kind = State(initialValue: memory.choices.last ?? .outdoorRun)
    }

    public var body: some View {
        NavigationStack {
            Form {
                kindSection
                Section {
                    if kind.isOnFoot { distanceRow }
                    timeRow
                    DatePicker("When", selection: $date, in: ...Date.now)
                }
                if kind.isOnFoot {
                    Section { paceLine }
                        .listRowBackground(Color.clear)
                }
                Section {
                    heartRateRow
                    if !kind.isOnFoot, takesDistance { distanceRow }
                } header: {
                    SectionLabel(kind.isOnFoot || !takesDistance ? "If you know it" : "If you know them")
                } footer: {
                    Text("Cardio your watch or app saves to Apple Health comes in on its own.")
                }
                if !kind.isOnFoot {
                    Section {
                        EffortChoice(selected: effort) { effort = $0 }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Add past cardio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .navigationDestination(isPresented: $picking) {
                CardioKindPicker(selected: kind) {
                    // Typed in the last kind's unit.
                    if RunFigure.scale(of: $0.exerciseID) != scale { distanceText = "" }
                    kind = $0
                    picking = false
                }
            }
            .onAppear { focus = kind.isOnFoot ? .distance : .time }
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

    private var timeDigits: String { TimeDigits.typed(timeTyped) }

    /// Miles on pounds and kilometres on kilograms, or a rower's metres.
    private var scale: DistanceUnit { RunFigure.scale(of: kind.exerciseID) }
    private var takesDistance: Bool { Catalog.exercise(kind.exerciseID)?.tracking.hasDistance ?? false }
    private var metres: Double? { DistanceTyping.metres(distanceText, scale: scale) }
    private var seconds: Double? { TimeDigits.seconds(timeDigits).flatMap { $0 >= 1 ? $0 : nil } }

    private var pace: Double? {
        metres.flatMap { RunRecords.pace(metres: $0, seconds: seconds, unit: RunUnit(.current)) }
    }

    private var entry: RunEntry? {
        guard let seconds else { return nil }
        let bpm = Int(heartRateText).flatMap { (30...250).contains($0) ? $0 : nil }
        let felt = kind.isOnFoot ? nil : effort
        let detail =
            bpm == nil && felt == nil
            ? nil : RunDetailRecord(avgBpm: bpm, maxBpm: nil, elevationGainM: nil, effort: felt, splits: [])
        // It ends when it was logged for, so it never reaches past now.
        let start = min(date, .now).addingTimeInterval(-seconds)
        let entry = RunEntry(
            exerciseID: kind.exerciseID, startedAt: start,
            metres: kind.isOnFoot || takesDistance ? metres ?? 0 : 0, seconds: seconds, detail: detail)
        return entry.isComplete ? entry : nil
    }

    private func save() {
        guard let entry, let workout = WorkoutLog(context: context).logRun(entry) else { return }
        memory.choose(kind)
        dismiss()
        onSaved(workout.id)
    }
}

// Its rows.
extension AddCardioSheet {
    /// The lifter doing it, in the light of the hour it started, over the row that changes the kind.
    private var kindSection: some View {
        Section {
            if !typeSize.isAccessibilitySize {
                LiftScene(kind.exerciseID, light: TrailLight(at: date), across: 0.76)
                    .frame(height: 96)
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
            }
            Button {
                picking = true
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: kind.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text("Change the kind").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: Space.s2)
                    Chevron()
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private var distanceRow: some View {
        LabeledContent {
            HStack(spacing: Space.s1) {
                TextField("Distance", text: $distanceText, prompt: kind.isOnFoot ? Text(verbatim: "0") : optional)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .focused($focus, equals: .distance)
                if kind.isOnFoot || !distanceText.isEmpty {
                    Text(verbatim: scale.symbol().rawValue).foregroundStyle(Palette.ink2)
                }
            }
        } label: {
            Text("Distance")
        }
    }

    private var timeRow: some View {
        LabeledContent {
            TextField("Time", text: $timeTyped, prompt: Text(verbatim: "0:00"))
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .focused($focus, equals: .time)
                // Digits fill m:ss from the right, the way the set keypad takes a time. Put back after
                // each key: a binding that rewrites what was typed leaves the field showing "4210".
                .onChange(of: timeTyped) { _, typed in
                    let text = TimeDigits.text(TimeDigits.typed(typed))
                    if text != typed { timeTyped = text }
                }
        } label: {
            Text("Time")
        }
    }

    private var heartRateRow: some View {
        LabeledContent {
            HStack(spacing: Space.s1) {
                TextField("Average heart rate", text: $heartRateText, prompt: optional)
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

    private var optional: Text { Text("Optional") }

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
}
