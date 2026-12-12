import DesignSystem
import Store
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import os

/// You › Your data: the change log, import and export, and where your data
/// lives and syncs.
struct DataScreen: View {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "export")

    let syncStatus: SyncService.Status
    let onChangeLog: () -> Void
    let onImport: () -> Void

    @Environment(\.modelContext) private var context
    @State private var export: (document: ExportDocument, name: String)?
    @State private var exportFailed = false

    var body: some View {
        Form {
            Section {
                link("Change log", detail: "Every edit by you or your AI, with Undo", symbol: "clock.arrow.circlepath")
                {
                    onChangeLog()
                }
                NavigationLink {
                    ImportHistoryScreen(onImport: onImport)
                } label: {
                    label(
                        "Import history", detail: "From Strong, Hevy or CSV, with Undo", symbol: "square.and.arrow.down"
                    )
                }
            } footer: {
                Text("Your data is yours. Your AI sees the same structure Topset stores.")
            }
            Section {
                link("Export everything", detail: "JSON: workouts, programs, settings", symbol: "curlybraces") {
                    exportJSON()
                }
                link("Export sets", detail: "CSV: one row per set, for spreadsheets", symbol: "tablecells") {
                    exportCSV()
                }
            } header: {
                SectionLabel("Export")
            } footer: {
                if exportFailed { Text("That export couldn't be made. Try again.") }
            }
            Section {
                LabeledContent("Sync", value: SettingsScreen.text(for: syncStatus))
            } footer: {
                Text(
                    "Workouts are saved on this phone first, so logging never waits for the network. Everything syncs when you're back online."
                )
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

    private func link(
        _ title: LocalizedStringKey, detail: LocalizedStringKey, symbol: String, action: @escaping () -> Void
    )
        -> some View
    {
        Button(action: action) { label(title, detail: detail, symbol: symbol) }
    }

    private func label(_ title: LocalizedStringKey, detail: LocalizedStringKey, symbol: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundStyle(Palette.ink)
                Text(detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        } icon: {
            Image(systemName: symbol).foregroundStyle(Palette.accentText)
        }
    }

    private func exportJSON() {
        do {
            let data = try HistoryExport(context: context).json()
            export = (ExportDocument(data: data, contentType: .json), HistoryExport.fileName("json"))
            exportFailed = false
        } catch {
            Self.log.error("Could not export: \(error.localizedDescription, privacy: .public)")
            exportFailed = true
        }
    }

    private func exportCSV() {
        let data = Data(HistoryExport(context: context).csv().utf8)
        export = (ExportDocument(data: data, contentType: .commaSeparatedText), HistoryExport.fileName("csv"))
        exportFailed = false
    }
}
