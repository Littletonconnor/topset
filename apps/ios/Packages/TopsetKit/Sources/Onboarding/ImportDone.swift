import Store

/// What an import brought in, for the screen after it.
struct ImportDone: Hashable, Identifiable {
    let source: HistoryFile.Source
    let summary: HistoryFile.Summary
    let starting: [HistoryImporter.StartingNumber]

    var id: String { "\(source.rawValue)|\(summary.firstDate)|\(summary.lastDate)|\(summary.workouts)" }
}
