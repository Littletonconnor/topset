import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// The block check-in: the next block's purpose and length, then each change
/// Topset suggests from how this block went, with its reason and a switch.
/// Start block keeps the switches; the next block starts the day after this
/// one ends. Loads keep moving on their own every session, so nothing here
/// is about weights.
public struct NextBlockScreen: View {
    let onClose: () -> Void

    @Environment(\.modelContext) private var context
    @State private var checkIn: BlockCheckIn?
    @State private var off: Set<String> = []
    /// "Monday, Dec 21", formatted once on load.
    @State private var startsText = ""

    public init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack {
            Group {
                if let checkIn {
                    NextBlockForm(checkIn: checkIn, off: $off)
                } else {
                    Color.clear
                }
            }
            .background(Palette.bg)
            .navigationTitle("Next block")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { onClose() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                if let checkIn {
                    PrimaryButton(
                        String(localized: "Start block \(checkIn.next)"),
                        detail: startsText
                    ) { start(checkIn) }
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
                }
            }
        }
        .task { load() }
    }

    /// The check-in for today, every change on except a swap with no lift picked.
    /// Closes when there is nothing to check in on: the block ended or was answered.
    private func load() {
        guard let found = ProgramBook(context: context).blockCheckIn() else {
            onClose()
            return
        }
        checkIn = found
        startsText = found.startsOn.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
        off = Set(found.changes.filter { !$0.isReady }.map(\.id))
    }

    private func start(_ checkIn: BlockCheckIn) {
        ProgramBook(context: context).answer(checkIn, off: off)
        onClose()
    }
}

/// The check-in's list: the block, Hard sets a week, Lifts, and what stays.
struct NextBlockForm: View {
    let checkIn: BlockCheckIn
    @Binding var off: Set<String>

    var body: some View {
        Form {
            Section {
                if checkIn.changes.isEmpty {
                    Text("Same days, lifts and sets as block \(checkIn.block).")
                        .listRowBackground(Palette.surface1)
                }
            } header: {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Block \(checkIn.next)").font(.topsetTitle2).foregroundStyle(Palette.ink)
                    Text(verbatim: checkIn.summary).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .textCase(nil)
                .padding(.bottom, Space.s2)
                .listRowInsets(EdgeInsets())
            }
            let sets = checkIn.changes.filter(\.isSets)
            if !sets.isEmpty || checkIn.keptLine != nil {
                Section {
                    ForEach(sets) { row($0) }
                } header: {
                    SectionLabel("Hard sets a week")
                } footer: {
                    if let kept = checkIn.keptLine { Text(verbatim: kept) }
                }
            }
            let lifts = checkIn.changes.filter { !$0.isSets }
            if !lifts.isEmpty {
                Section {
                    ForEach(lifts) { row($0) }
                } header: {
                    SectionLabel("Lifts")
                }
            }
            Section {
                EmptyView()
            } footer: {
                Text("Loads and reps still progress every session. These changes set the block's structure.")
            }
        }
        .scrollContentBackground(.hidden)
        .cue(.selection, trigger: off)
    }

    /// The change and its reason, with a switch; a swap with no lift picked stays off.
    private func row(_ change: BlockCheckIn.Change) -> some View {
        Toggle(
            isOn: Binding(
                get: { !off.contains(change.id) },
                set: { isOn in
                    if isOn { off.remove(change.id) } else { off.insert(change.id) }
                })
        ) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                    Text(verbatim: change.title)
                    if let value = change.value {
                        Text(verbatim: value).monospacedDigit().foregroundStyle(Palette.ink2)
                    }
                }
                Text(
                    verbatim: change.isReady
                        ? change.reason : String(localized: "Pick a lift that trains the same muscle.")
                )
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
            }
        }
        .disabled(!change.isReady)
        .listRowBackground(Palette.surface1)
    }
}

#Preview {
    NextBlockForm(checkIn: .preview, off: .constant([]))
        .background(Palette.bg)
}

extension BlockCheckIn {
    /// The canvas's block check-in: two set changes, a swap and a new rep range.
    static var preview: BlockCheckIn {
        BlockCheckIn(
            programID: "prg_1", block: 2, weeks: 5, purpose: "Build", lighterLastWeek: true,
            endsOn: .now.addingTimeInterval(3 * 86_400), startsOn: .now.addingTimeInterval(4 * 86_400),
            changes: [
                Change(
                    id: "sets:chest", kind: .sets(group: "Chest", from: 12, to: 14),
                    reason: "Bench and incline flat for 3 weeks, ratings steady.",
                    edits: [.updatePrescription(slotKey: "push-a.1", set: PrescriptionPatch(sets: 4))]),
                Change(
                    id: "sets:side_delts", kind: .sets(group: "Side delts", from: 14, to: 12),
                    reason: "Flat while ratings climbed: too much to recover from.",
                    edits: [.updatePrescription(slotKey: "push-a.3", set: PrescriptionPatch(sets: 3))]),
                Change(
                    id: "swap:push-a.2", kind: .swap(from: "Incline bench press", to: "Incline dumbbell press"),
                    reason: "Incline bench stalled again after a reset.",
                    edits: [.swapExercise(slotKey: "push-a.2", exerciseID: "incline-dumbbell-bench-press", with: nil)]),
                Change(
                    id: "rep_range:legs-b.2",
                    kind: .reps(
                        exercise: "Leg press", from: WireRange(min: 10, max: 15), to: WireRange(min: 6, max: 10)),
                    reason: "Same reps for 2 blocks.",
                    edits: [
                        .updatePrescription(
                            slotKey: "legs-b.2", set: PrescriptionPatch(reps: WireRange(min: 6, max: 10)))
                    ]),
            ],
            kept: ["Back", "Quads", "Arms"])
    }
}
