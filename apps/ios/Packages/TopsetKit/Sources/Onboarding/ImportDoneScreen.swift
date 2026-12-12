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
            Section {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.topsetLargeTitle)
                        .imageScale(.large)
                        .foregroundStyle(Palette.accentText)
                        .accessibilityHidden(true)
                    Text("\(done.summary.workouts) workouts are in")
                        .font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                    Text(
                        "\(done.summary.firstDate) to \(done.summary.lastDate), from \(done.source.title). Next targets now start from these numbers."
                    )
                    .font(.topsetBody).foregroundStyle(Palette.ink2)
                }
                .listRowBackground(Color.clear)
                .padding(.top, Space.s6)
            }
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
