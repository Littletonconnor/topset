import DesignSystem
import Store
import SwiftUI
import Training

/// How levels work, behind the ⓘ beside one: what a level compares, worked
/// through with the lifter's own best set, then which sets count and how to move up.
struct StrengthLevelsSheet: View {
    let lift: LiftStanding
    let details: LifterDetails
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var editing = false

    var body: some View {
        NavigationStack {
            Form {
                SceneSection(
                    SceneCard(
                        lift.id,
                        title: StrengthText.verdict(lift).map { Text(verbatim: $0) }
                            ?? Text("You against lifters like you"),
                        detail: Text("For your sex, body weight and age."), size: .strip))
                facts
                mine
            }
            .font(.topsetBody)
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("How levels work")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .sheet(isPresented: $editing) {
                StrengthDetailsSheet(details: details) {
                    onSaved()
                    // This lift's example was worked out from the old details.
                    dismiss()
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private var facts: some View {
        if let example = StrengthText.example(lift) {
            Section {
                ForEach(example, id: \.label) { step in
                    LabeledContent {
                        Text(verbatim: step.value).monospacedDigit().foregroundStyle(Palette.ink)
                    } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(verbatim: step.label)
                            if let detail = step.detail {
                                Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            }
                        }
                    }
                }
            } header: {
                SectionLabel(verbatim: lift.name)
            }
        }
        Section {
            Text(verbatim: StrengthText.whatCounts(lift))
        } header: {
            SectionLabel("What counts")
        }
        Section {
            Text(verbatim: StrengthText.movingUp(lift))
        } header: {
            SectionLabel("Moving up")
        }
    }

    private var mine: some View {
        Section {
            Button {
                editing = true
            } label: {
                SideBySide {
                    Text("Your details").foregroundStyle(Palette.ink)
                } trailing: {
                    HStack(spacing: Space.s2) {
                        Text(verbatim: StrengthText.details(details)).foregroundStyle(Palette.ink2)
                        Chevron()
                    }
                }
            }
        }
    }
}
