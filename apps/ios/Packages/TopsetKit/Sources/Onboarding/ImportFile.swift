import Store
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// The Files picker for an export, and the import that follows with nothing
/// to answer. A file that brings nothing in says why on a page of its own.
struct ImportFile: ViewModifier {
    @Binding var isPicking: Bool
    let onAdded: (HistoryImporter.Added) -> Void

    @Environment(\.modelContext) private var context
    @State private var stopped: HistoryImporter.Arrival?

    /// Every file the picker lets the lifter choose. Exports arrive as `.csv`,
    /// `.xlsx` (MacroFactor), `.txt` or with no extension at all, and Files shows a file outside this
    /// list greyed out and leaves it out of search, so any data file is
    /// allowed and the reader says when one isn't an export.
    static let pickable: [UTType] = [
        .commaSeparatedText, .tabSeparatedText, .spreadsheet, .plainText, .text, .data,
    ]

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: $isPicking, allowedContentTypes: Self.pickable) { result in
                switch result {
                case .success(let url): bringIn(url)
                case .failure: stopped = .unopened
                }
            }
            .navigationDestination(item: $stopped) { arrival in
                ImportStoppedScreen(arrival) { stopped = nil }
            }
    }

    private func bringIn(_ url: URL) {
        Task {
            let arrival = await HistoryImporter(context: context).bringIn(from: url)
            if case .added(let added) = arrival { onAdded(added) } else { stopped = arrival }
        }
    }
}
