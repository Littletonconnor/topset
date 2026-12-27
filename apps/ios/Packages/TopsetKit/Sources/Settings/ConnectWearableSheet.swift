import DesignSystem
import SwiftUI

/// You › Health and wearables › Connect a wearable: the lifter picks what they wear and
/// reads the steps for that one alone.
struct ConnectWearableSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var wearable = Wearable.appleWatch

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("I use", selection: $wearable) {
                        ForEach(Wearable.allCases) { Text($0.name).tag($0) }
                    }
                }
                Section {
                    ForEach(Array(wearable.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                            StepNumber(index + 1)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(step.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                                Text(step.detail).foregroundStyle(Palette.ink2)
                            }
                        }
                        .padding(.vertical, Space.s1)
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Connect a wearable")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
