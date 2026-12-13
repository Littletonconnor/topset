import DesignSystem
import Store
import SwiftUI
import UniformTypeIdentifiers

/// Bring your history: share an export to Topset, or pick one from Files,
/// check what it holds, and import it. The setup step after Connect your AI,
/// and the first screen of Import from You › Your data.
struct ImportStepScreen: View {
    /// The quiet button under Choose a file during setup ("Not now"). Nil in
    /// the sheet, which has Cancel in its navigation bar instead.
    let secondary: LocalizedStringKey?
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

    /// Every file the picker lets the lifter choose. Exports arrive as `.csv`,
    /// `.xlsx` (MacroFactor), `.txt` or with no extension at all, and Files shows a file outside this
    /// list greyed out and leaves it out of search, so any data file is
    /// allowed and the reader says when one isn't an export.
    static let pickable: [UTType] = [
        .commaSeparatedText, .tabSeparatedText, .spreadsheet, .plainText, .text, .data,
    ]

    var body: some View {
        SetupScaffold(
            title: "Bring your history",
            subtitle: "Your bests and first targets start where you left off.",
            primary: "Choose a file",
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
                    Image(glyph: "square.and.arrow.up").foregroundStyle(Palette.accentText)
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
                    "Any other app", detail: "A CSV or Excel file with a row per set: date, exercise, weight, reps",
                    systemImage: "tablecells")
            } header: {
                SectionLabel("Where each app keeps its export")
            } footer: {
                VStack(alignment: .leading, spacing: Space.s2) {
                    if unreadable {
                        Text("That file couldn't be opened. Try exporting it again.").foregroundStyle(Palette.alert)
                    }
                    Text("Undo any import in You › Your data › Import history.")
                }
            }
        }
        .fileImporter(isPresented: $picking, allowedContentTypes: Self.pickable) { result in
            pick(result)
        }
        .navigationDestination(item: $choice) { choice in
            ImportReviewScreen(choice: choice, onDone: onDone)
        }
    }

    private func pick(_ result: Result<URL, any Error>) {
        // A file that is not an export is part of normal use: the screen says so, nothing is reported.
        if let loaded = try? ImportChoice.load(result.get()) {
            choice = loaded
            unreadable = false
        } else {
            unreadable = true
        }
    }
}

/// Import outside setup: the same screens in a sheet. `AppFeature` presents it
/// from You › Your data, and with the file when one is shared to Topset.
public struct ImportHistoryFlow: View {
    private let file: URL?
    @Environment(\.dismiss) private var dismiss
    /// The shared file, read once off the main thread when the sheet opens.
    @State private var shared: ImportChoice?
    @State private var openFailed = false

    /// `file` is an export shared to Topset; nil starts at Bring your history.
    public init(file: URL? = nil) {
        self.file = file
    }

    public var body: some View {
        NavigationStack {
            Group {
                if file == nil {
                    ImportStepScreen(secondary: nil) { dismiss() }
                } else if let shared {
                    ImportReviewScreen(choice: shared) { dismiss() }
                } else if openFailed {
                    ImportProblemView(
                        title: "This file couldn't be opened",
                        detail: "Share it to Topset again from the app you exported it from.",
                        systemImage: "doc.badge.ellipsis", onDone: { dismiss() })
                } else {
                    Color.clear.background(Palette.bg)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .task {
            guard let file, shared == nil, !openFailed else { return }
            let loaded = await Task.detached(priority: .userInitiated) { try? ImportChoice.load(file) }.value
            if let loaded { shared = loaded } else { openFailed = true }
        }
    }
}
