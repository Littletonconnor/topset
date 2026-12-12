import DesignSystem
import Store
import SwiftUI
import UniformTypeIdentifiers

/// Bring your history: share an export to Topset, or pick one from Files,
/// check what it holds, and import it. The setup step after Connect your AI,
/// and the first screen of Import from You › Your data.
struct ImportStepScreen: View {
    let secondary: LocalizedStringKey
    let onDone: () -> Void

    @State private var picking = false
    @State private var choice: ImportChoice?
    @State private var unreadable = false

    /// Where each app keeps its export, in the app's own words.
    private static let sources: [(HistoryFile.Source, LocalizedStringKey)] = [
        (.macroFactor, "More › Data Export › Granular Export › Export Workout Log"),
        (.strong, "Settings › Export Strong Data"),
        (.hevy, "Settings › Export & Import Data › Export Workouts"),
        (.fitbod, "Settings › Export Workout Data"),
    ]

    var body: some View {
        SetupScaffold(
            title: "Bring your history",
            subtitle: "Your bests and first targets start where you left off.",
            primary: "Choose a file",
            footnote: "Undo any import in You › Your data › Import history.",
            secondary: secondary,
            onSecondary: onDone,
            onPrimary: { picking = true }
        ) {
            Section {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Fastest: share it to Topset").font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text("Export in your old app, tap Share, then Topset. The import opens by itself.")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                } icon: {
                    Image(systemName: "square.and.arrow.up").foregroundStyle(Palette.accentText)
                }
                .padding(.vertical, 2)
            }
            Section {
                ForEach(Self.sources, id: \.0) { source, path in
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: source.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            Text(path).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    } icon: {
                        ImportSourceTile(source)
                    }
                    .padding(.vertical, 2)
                }
                PrimerRow(
                    "Any other app", detail: "A CSV with a row per set: date, exercise, weight, reps",
                    systemImage: "tablecells")
            } header: {
                SectionLabel("Where each app keeps its export")
            } footer: {
                if unreadable {
                    Text("That file couldn't be opened. Try exporting it again.").foregroundStyle(Palette.alert)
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
/// from You › Your data, and with the file when one is shared to Topset.
public struct ImportHistoryFlow: View {
    private let file: URL?
    @Environment(\.dismiss) private var dismiss
    /// The shared file, read once when the sheet opens.
    @State private var shared: ImportChoice?

    /// `file` is an export shared to Topset; nil starts at Bring your history.
    public init(file: URL? = nil) {
        self.file = file
    }

    public var body: some View {
        NavigationStack {
            if file == nil {
                ImportStepScreen(secondary: "Cancel") { dismiss() }
            } else if let shared {
                ImportReviewScreen(choice: shared) { dismiss() }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { dismiss() }
                        }
                    }
            } else {
                Color.clear.background(Palette.bg)
            }
        }
        .task {
            guard let file, shared == nil else { return }
            shared = (try? ImportChoice.load(file)) ?? ImportChoice(fileName: file.lastPathComponent, text: "")
        }
    }
}
