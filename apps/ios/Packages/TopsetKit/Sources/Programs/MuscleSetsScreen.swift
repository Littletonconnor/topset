import DesignSystem
import Store
import SwiftUI
import Training

/// The program's sets a week for each muscle, behind a row on a finished
/// week: the ones off their range first, the rest under one row. A tap on a
/// muscle changes its sets from next week.
struct MuscleSetsScreen: View {
    let review: WeeklyCheckIn
    /// False once the program has ended: nothing is left to change.
    let canChange: Bool
    /// The muscle and the change in its sets a week.
    let onChange: (MuscleChoice, Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var choice: MuscleChoice?

    var body: some View {
        let (off, inRange) = MuscleSetsRow.split(review.muscles)
        let most = MuscleSetsRow.most(review.muscles)
        List {
            Section {
                ForEach(off) { button($0, most: most) }
                if !inRange.isEmpty {
                    DisclosureGroup {
                        ForEach(inRange) { button($0, most: most) }
                    } label: {
                        Text(verbatim: MuscleSetsRow.inRangeText(inRange.count, of: review.muscles.count))
                            .font(.topsetBody)
                    }
                }
            } header: {
                SectionLabel("Planned sets a week")
            } footer: {
                if canChange { Text("Tap a muscle to raise or lower its sets.") }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Sets per muscle")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $choice) { choice in
            MuscleSetsSheet(choice: choice) { change in
                self.choice = nil
                guard change != 0 else { return }
                // Back to the week, which says what changed and undoes it.
                onChange(choice, change)
                dismiss()
            }
        }
    }

    private func button(_ line: WeeklyCheckIn.MuscleLine, most: Int) -> some View {
        Button {
            choice = MuscleChoice(line: line)
        } label: {
            MuscleSetsRow(line: line, most: most).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!canChange)
        .accessibilityHint(Text("Changes its sets from next week"))
        .listRowBackground(Palette.surface1)
    }
}

/// A muscle whose sets the lifter is changing.
struct MuscleChoice: Identifiable, Hashable {
    var line: WeeklyCheckIn.MuscleLine
    var id: MuscleGroup { line.group }
}
