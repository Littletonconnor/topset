import DesignSystem
import Store
import SwiftUI

/// Workouts from any other app, as a spreadsheet with a row for every set.
struct ImportFileScreen: View {
    let onAdded: (HistoryImporter.Added) -> Void

    @State private var picking = false

    var body: some View {
        SetupScaffold(
            title: "Bring a file",
            subtitle: "Export your workouts as CSV or Excel, then choose the file here.",
            scene: "front-rack-carry",
            primary: "Choose a file",
            onPrimary: { picking = true }
        ) {
            Section {
                Text("Date")
                Text("Exercise")
                Text("Weight")
                Text("Reps")
            } header: {
                SectionLabel("A row for each set, with")
            }
        }
        .modifier(ImportFile(isPicking: $picking, onAdded: onAdded))
    }
}

#Preview {
    NavigationStack { ImportFileScreen { _ in } }
}
