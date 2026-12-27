import SwiftUI

/// Superset with… and Edit superset, one sheet for the live workout and the
/// program day editor: the lifts in the order they're done (drag to reorder,
/// the letters follow), lifts on their own to add (three or more makes a
/// giant set) and the rest after each round. In a workout it then asks whether
/// the program changes too. Editing adds Ungroup. Features pass their lifts in
/// as plain values and open their own exercise list for From all exercises.
public struct SupersetSheet<AllExercises: View>: View {
    /// A lift as the sheet shows it: its drawing, name and plan line.
    public struct Lift: Identifiable, Hashable, Sendable {
        public let id: String
        public let exerciseID: String
        public let name: String
        /// "3 × 8–10 @ 8".
        public let detail: String

        public init(id: String, exerciseID: String, name: String, detail: String) {
            self.id = id
            self.exerciseID = exerciseID
            self.name = name
            self.detail = detail
        }
    }

    public struct Choice: Sendable {
        /// In the order they're done.
        public let lifts: [Lift]
        public let restSeconds: Int
        public let howLong: HowLong
    }

    let isEditing: Bool
    /// Lifts on their own that can join.
    let candidates: [Lift]
    /// Every lift is in the running program, so it can change from now on.
    let canReachProgram: Bool
    /// "1:30".
    let restText: (Int) -> String
    /// The full exercise list; it calls `add` with each lift it adds.
    let allExercises: (_ add: @escaping (Lift) -> Void) -> AllExercises
    let onDone: (Choice) -> Void
    let onUngroup: (HowLong) -> Void

    private let before: [Lift]
    private let restBefore: Int
    @State private var lifts: [Lift]
    @State private var restSeconds: Int
    /// Done or Ungroup, waiting for how long it lasts.
    @State private var asking: Ending?
    @State private var asksHowLong = false
    @State private var pickingFromAll = false
    @Environment(\.dismiss) private var dismiss

    public static var restChoices: [Int] { [30, 60, 90, 120, 180] }

    public init(
        lifts: [Lift], isEditing: Bool, candidates: [Lift], restSeconds: Int, canReachProgram: Bool,
        restText: @escaping (Int) -> String,
        @ViewBuilder allExercises: @escaping (_ add: @escaping (Lift) -> Void) -> AllExercises,
        onDone: @escaping (Choice) -> Void, onUngroup: @escaping (HowLong) -> Void
    ) {
        before = lifts
        restBefore = restSeconds
        _lifts = State(initialValue: lifts)
        _restSeconds = State(initialValue: restSeconds)
        self.isEditing = isEditing
        self.candidates = candidates
        self.canReachProgram = canReachProgram
        self.restText = restText
        self.allExercises = allExercises
        self.onDone = onDone
        self.onUngroup = onUngroup
    }

    public var body: some View {
        NavigationStack {
            List {
                SceneSection(
                    SceneCard(
                        lifts.last?.exerciseID ?? "other",
                        title: Text(verbatim: lifts.map(\.name).formatted(.list(type: .and))),
                        detail: Text("Back to back, then rest."), size: .strip))
                liftsSection
                addSection
                restSection
                if isEditing { ungroupSection }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(isEditing ? "Superset" : "Superset with…")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        end(.done)
                    }
                    .disabled(lifts.count < 2)
                }
            }
            .sheet(isPresented: $pickingFromAll) {
                allExercises { lift in lifts.append(lift) }
            }
        }
        .asksHowLong(isPresented: $asksHowLong, in: .workout) { howLong in
            if let asking { finish(asking, howLong) }
        }
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled(lifts != before || restSeconds != restBefore)
    }

    private enum Ending {
        case done, ungroup
    }

    private func end(_ ending: Ending) {
        guard canReachProgram, ending == .ungroup || lifts != before || restSeconds != restBefore || !isEditing else {
            return finish(ending, .once)
        }
        asking = ending
        asksHowLong = true
    }

    private func finish(_ ending: Ending, _ howLong: HowLong) {
        switch ending {
        case .done: onDone(Choice(lifts: lifts, restSeconds: restSeconds, howLong: howLong))
        case .ungroup: onUngroup(howLong)
        }
        dismiss()
    }

    private var liftsSection: some View {
        Section {
            ForEach(Array(lifts.enumerated()), id: \.element.id) { index, lift in
                row(lift, letter: Self.letter(index))
            }
            .onMove { lifts.move(fromOffsets: $0, toOffset: $1) }
            .onDelete { lifts.remove(atOffsets: $0) }
        } header: {
            Text("Lifts, in order")
        }
    }

    private var addSection: some View {
        Section {
            ForEach(remaining) { lift in
                Button {
                    Motion.animate(.layout) { lifts.append(lift) }
                } label: {
                    Label(lift.name, systemImage: "plus")
                }
            }
            Button {
                pickingFromAll = true
            } label: {
                Label("From all exercises", systemImage: "magnifyingglass")
            }
        } header: {
            Text("Add a lift")
        } footer: {
            Text("Three or more lifts make a giant set.")
        }
    }

    private var restSection: some View {
        Section("Rest after each round") {
            Picker("Rest after each round", selection: $restSeconds) {
                ForEach(restOptions, id: \.self) { Text(verbatim: restText($0)).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }

    private var ungroupSection: some View {
        Section {
            Button("Ungroup", role: .destructive) {
                end(.ungroup)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

extension SupersetSheet {
    fileprivate func row(_ lift: Lift, letter: String) -> some View {
        HStack(spacing: Space.s3) {
            StepNumber(letter: letter)
            ExerciseIcon(lift.exerciseID, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: lift.name).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(1)
                Text(verbatim: lift.detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Lifts that can still join: not chosen yet.
    fileprivate var remaining: [Lift] {
        let chosen = Set(lifts.map(\.id))
        return candidates.filter { !chosen.contains($0.id) }
    }

    fileprivate var restOptions: [Int] {
        Self.restChoices.contains(restSeconds) ? Self.restChoices : (Self.restChoices + [restSeconds]).sorted()
    }

    /// "A", "B", "C" by place, "Z" past the alphabet.
    static func letter(_ index: Int) -> String {
        String(UnicodeScalar(UInt8(65 + min(max(index, 0), 25))))
    }
}
