import DesignSystem
import Store
import SwiftUI

/// Workouts are in: how many, the span, and where each main lift now starts.
/// In setup, Done goes on to the first program; in a sheet, it closes.
struct ImportDoneScreen: View {
    let done: ImportDone
    let onDone: () -> Void

    var body: some View {
        Form {
            SceneSection(
                SceneCard(
                    done.starting.first?.exerciseID ?? "clean-and-jerk",
                    title: Text("\(done.summary.workouts) workouts are in"),
                    detail: Text(
                        "\(done.summary.monthSpan), from \(done.source.title). Next targets now start from these numbers."
                    )))
            if !done.starting.isEmpty {
                Section {
                    ForEach(done.starting) { ImportStartingRow(number: $0, showsSet: false) }
                } header: {
                    SectionLabel("Starting numbers")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationBarBackButtonHidden()
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: Space.s2) {
                PrimaryButton("Done", action: onDone)
                Text("Your AI sees this history too, marked as imported.")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }
}
