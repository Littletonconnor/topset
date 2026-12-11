import DesignSystem
import Store
import SwiftUI
import UniformTypeIdentifiers

/// Bring your history: pick an export from Strong, Hevy or a CSV, check what
/// it holds, and import it. The setup step after Connect your AI, and the
/// first screen of Import from You › Your data.
struct ImportStepScreen: View {
    let secondary: LocalizedStringKey
    let onDone: () -> Void

    @State private var picking = false
    @State private var choice: ImportChoice?
    @State private var unreadable = false

    var body: some View {
        SetupScaffold(
            title: "Bring your history",
            subtitle: "Import workouts from another app, so your first targets start where you left off.",
            primary: "Choose a file",
            footnote: "Undo any import in You › Your data › Import history.",
            secondary: secondary,
            onSecondary: onDone,
            onPrimary: { picking = true }
        ) {
            Section {
                PrimerRow("Strong", detail: "Settings › Export data › CSV", systemImage: "square.and.arrow.up")
                PrimerRow(
                    "Hevy", detail: "Settings › Export & import data › Export workouts",
                    systemImage: "square.and.arrow.up")
                PrimerRow("Any CSV", detail: "One row per set: date, exercise, weight, reps", systemImage: "tablecells")
            } footer: {
                if unreadable {
                    Text("That file couldn't be opened. Try exporting it again.").foregroundStyle(Palette.danger)
                }
            }
        }
        .fileImporter(isPresented: $picking, allowedContentTypes: [.commaSeparatedText, .plainText, .text]) { result in
            pick(result)
        }
        .navigationDestination(item: $choice) { choice in
            ImportReviewScreen(choice: choice, onDone: onDone)
        }
    }

    private func pick(_ result: Result<URL, any Error>) {
        do {
            choice = try ImportChoice.load(result.get())
            unreadable = false
        } catch {
            unreadable = true
        }
    }
}

/// Import outside setup: the same screens in a sheet. `AppFeature` presents it
/// from You › Your data.
public struct ImportHistoryFlow: View {
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        NavigationStack {
            ImportStepScreen(secondary: "Cancel") { dismiss() }
        }
    }
}
