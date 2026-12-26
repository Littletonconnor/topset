import DesignSystem
import HistoryFiles
import Store
import SwiftData
import SwiftUI

/// You › Your data: sync (opens `SyncScreen`), export, import and Delete all data. The change log
/// lives in Train.
struct DataScreen: View {
    /// "Synced just now", "Sending 1 change": the Sync row's second line.
    let syncDetail: String
    let onImport: () -> Void
    /// Deletes every workout and program, on the server and then this phone. Nil when done.
    let onDeleteAll: () async -> SyncService.DeleteFailure?

    @Environment(\.modelContext) private var context
    @State private var workouts = 0
    @Query(HistoryImporter.history) private var batches: [ImportBatch]

    var body: some View {
        Form {
            SceneSection(
                SceneCard(
                    "trap-bar-deadlift",
                    title: workouts == 0
                        ? Text("Your training is yours") : Text("^[\(workouts) workout](inflect: true), all yours"),
                    detail: Text("Take every set and note with you, any time.")))
            Section {
                NavigationLink(value: SettingsPage.sync) {
                    SettingsLabel("Sync", verbatimDetail: syncDetail, symbol: "externaldrive.badge.checkmark")
                }
            } footer: {
                Text("Logging works offline. Changes sync when you're back online.")
            }
            Section(label: "Export") {
                NavigationLink {
                    ExportScreen()
                } label: {
                    SettingsLabel("Export", detail: "Spreadsheet or JSON, any months", symbol: "square.and.arrow.up")
                }
            } footer: {
                Text("Every workout, set and note, in a file you keep.")
            }
            Section(label: "Import") {
                NavigationLink {
                    ImportHistoryScreen(onImport: onImport)
                } label: {
                    SettingsLabel(
                        "Import history", verbatimDetail: Self.importDetail(batches.first),
                        symbol: "square.and.arrow.down")
                }
            }
            deleteSection
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .onAppear { workouts = WorkoutQuery.count(in: context) }
        .navigationTitle("Your data")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var deleteSection: some View {
        DeleteSection(
            title: "Delete all data",
            footer: "Removes every workout, program and recap. Your account, settings and AI connections stay.",
            question: "Delete all your training data?",
            message: "Every workout, program and recap is deleted for good. Export first to keep a copy.",
            delete: onDeleteAll)
    }

    /// The latest import, "Strong · 214 workouts", or where imports come from.
    static func importDetail(_ latest: ImportBatch?) -> String {
        guard let latest else { return String(localized: "From another app, a file or screenshots") }
        return latest.workoutCount == 1
            ? String(localized: "\(latest.source.title) · 1 workout")
            : String(localized: "\(latest.source.title) · \(latest.workoutCount) workouts")
    }
}
