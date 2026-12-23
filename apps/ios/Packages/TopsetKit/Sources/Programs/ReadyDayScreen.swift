import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// One day of a ready-made program before it starts: every lift with its sets,
/// reps and what it is there for. Tap one to swap it.
struct ReadyDayScreen: View {
    let draft: PlanDraft
    let dayKey: String
    let input: ReadyProgram.Input

    @State private var opened: Prescription?

    var body: some View {
        if let day = draft.day(dayKey) {
            List {
                Section {
                    ForEach(day.prescriptions) { slot in
                        Button {
                            opened = slot
                        } label: {
                            row(slot)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint(Text("Opens its swaps"))
                        .listRowBackground(Palette.surface1)
                    }
                } header: {
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text(verbatim: day.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: Self.line(day)).font(.topsetCallout).foregroundStyle(Palette.ink2)
                    }
                    .textCase(nil)
                    .padding(.bottom, Space.s3)
                    .listRowInsets(EdgeInsets())
                } footer: {
                    Text("Tap a lift to swap it.")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .titleOnScroll(day.name, after: 72)
            .sheet(item: $opened) { slot in
                ReadyLiftSheet(
                    prescription: slot, swaps: ReadyProgram.swaps(for: slot.exerciseID, in: day, input: input)
                ) { draft.swap(slot.slotKey, to: $0) }
            }
        }
    }

    private func row(_ slot: Prescription) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            ExerciseIcon(slot.exerciseID, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(slot.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: PlanText.setsAndReps(slot)).font(.topsetFootnote).monospacedDigit()
                    .foregroundStyle(Palette.ink)
                if let why = ReadyProgram.why(slot.exerciseID) {
                    Text(verbatim: why).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.vertical, Space.s1)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// "Monday · 6 exercises · 18 sets · ~45 min".
    static func line(_ day: ProgramDay) -> String {
        [day.weekday?.name, PlanText.summary(day)].compactMap { $0 }.joined(separator: " · ")
    }
}
