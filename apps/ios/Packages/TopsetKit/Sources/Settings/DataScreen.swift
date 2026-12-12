import DesignSystem
import Store
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import os

/// You › Your data: sync, export and import. The change log lives in
/// Programs.
struct DataScreen: View {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "export")

    let syncStatus: SyncService.Status
    let onImport: () -> Void

    @Environment(\.modelContext) private var context
    @State private var export: (document: ExportDocument, name: String)?
    @State private var exportFailed = false

    var body: some View {
        Form {
            Section {
                LabeledContent {
                    Text(verbatim: SettingsScreen.text(for: syncStatus))
                        .foregroundStyle(syncStatus == .upToDate ? Palette.ready : Palette.ink2)
                } label: {
                    SettingsLabel("Sync", symbol: "externaldrive.badge.checkmark")
                }
            } footer: {
                Text("Logging works offline. Changes sync the moment you're back online.")
            }
            Section {
                Button {
                    exportJSON()
                } label: {
                    SettingsLabel(
                        "All workouts as JSON", detail: "Every set, program and note", symbol: "square.and.arrow.up")
                }
                Button {
                    exportCSV()
                } label: {
                    SettingsLabel("All sets as CSV", detail: "One row per set, for spreadsheets", symbol: "tablecells")
                }
            } header: {
                SectionLabel("Export")
            } footer: {
                if exportFailed {
                    Text("That export couldn't be made. Try again.")
                } else {
                    Text("Your data is yours. Your AI sees the same structure Topset stores.")
                }
            }
            Section(label: "Import") {
                NavigationLink {
                    ImportHistoryScreen(onImport: onImport)
                } label: {
                    SettingsLabel(
                        "Import history", detail: "From MacroFactor, Strong, Hevy or Fitbod, with Undo",
                        symbol: "square.and.arrow.down")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Your data")
        .navigationBarTitleDisplayMode(.inline)
        .fileExporter(
            isPresented: .init(get: { export != nil }, set: { if !$0 { export = nil } }),
            document: export?.document,
            contentType: export?.document.contentType ?? .json,
            defaultFilename: export?.name
        ) { _ in export = nil }
    }

    private func exportJSON() {
        do {
            let data = try HistoryExport(context: context).json()
            export = (ExportDocument(data: data, contentType: .json), HistoryExport.fileName("json"))
            exportFailed = false
        } catch {
            Self.log.error("Could not export: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "settings.export")
            exportFailed = true
        }
    }

    private func exportCSV() {
        let data = Data(HistoryExport(context: context).csv().utf8)
        export = (ExportDocument(data: data, contentType: .commaSeparatedText), HistoryExport.fileName("csv"))
        exportFailed = false
    }
}
