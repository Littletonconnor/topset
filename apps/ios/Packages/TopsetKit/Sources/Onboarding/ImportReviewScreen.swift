import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// What a file holds, before anything is written: the app it came from, the
/// e1RM each main lift will start from, and how many names matched. The unit
/// is asked only when neither the header nor the loads say; unclear names go
/// to Check names, with best guesses filled in.
struct ImportReviewScreen: View {
    let choice: ImportChoice
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    /// Nil until known: from the header, the loads, the phone's history, or the lifter.
    @State private var unit: HistoryFile.Unit?
    @State private var needsUnit = false
    @State private var reading: Reading?
    @State private var unreadable = false
    @State private var resolutions: [String: String] = [:]
    @State private var checking = false
    @State private var checked = false
    @State private var imported: ImportDone?

    struct Reading {
        var file: HistoryFile
        var preview: HistoryImporter.Preview
    }

    var body: some View {
        Group {
            if unreadable {
                ImportProblemView(
                    title: "Topset can't read this file",
                    detail:
                        "“\(choice.fileName)” isn't a workout export Topset knows. Export again as CSV, from MacroFactor, Strong, Hevy or Fitbod.",
                    systemImage: "exclamationmark.circle", onDone: onDone)
            } else if let reading, reading.preview.summary.workouts == 0, reading.preview.duplicates > 0 {
                ImportProblemView(
                    title: "Already in Topset",
                    detail:
                        "All \(reading.preview.duplicates) workouts in this \(reading.file.source.title) file match ones you have, so there's nothing new to add.",
                    systemImage: "checkmark.circle", onDone: onDone)
            } else {
                form
            }
        }
        .background(Palette.bg)
        .navigationTitle("Import")
        .navigationBarTitleDisplayMode(.inline)
        .task { await firstRead() }
        .onChange(of: unit) { reread() }
        .onChange(of: resolutions) { reread() }
        .navigationDestination(isPresented: $checking) {
            if let reading {
                ImportNamesScreen(
                    source: reading.file.source, checks: reading.preview.checks,
                    newExercises: reading.preview.newExercises, matched: reading.preview.matched,
                    workouts: reading.preview.summary.workouts, resolutions: $resolutions, onImport: { apply() }
                )
                .onAppear { checked = true }
            }
        }
        .navigationDestination(item: $imported) { done in
            ImportDoneScreen(done: done, onDone: onDone)
        }
    }

    private var form: some View {
        Form {
            if let reading {
                ImportPreviewSections(
                    fileName: choice.fileName, file: reading.file, preview: reading.preview, needsUnit: needsUnit,
                    unit: $unit, onCheck: { checking = true })
            }
        }
        .scrollContentBackground(.hidden)
        .safeAreaBar(edge: .bottom) { action }
    }

    @ViewBuilder
    private var action: some View {
        if let preview = reading?.preview, preview.summary.workouts > 0 {
            VStack(spacing: Space.s2) {
                if needsUnit, unit == nil {
                    PrimaryButton("Import \(preview.summary.workouts) workouts") {}.disabled(true)
                    Text("Pick a unit to see your starting numbers.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                } else if !preview.checks.isEmpty, !checked {
                    PrimaryButton("Check \(preview.checks.count) names") { checking = true }
                } else {
                    PrimaryButton("Import \(preview.summary.workouts) workouts") { apply() }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }

    /// Reads the file off the main thread, then settles the unit: the header's,
    /// else the loads', else the phone's history, else the lifter's answer.
    private func firstRead() async {
        guard reading == nil, !unreadable else { return }
        let text = choice.text
        let file = await Task.detached(priority: .userInitiated) { try? HistoryFile.read(text) }.value
        guard let file else {
            unreadable = true
            return
        }
        needsUnit = file.needsUnit
        let importer = HistoryImporter(context: context)
        unit = file.needsUnit ? file.unitFromLoads ?? importer.unitFromHistory(file) : .pounds
        let settled = unit == .kilograms ? (try? HistoryFile.read(text, unit: .kilograms)) ?? file : file
        reading = Reading(file: settled, preview: importer.preview(settled, resolutions: resolutions))
    }

    /// Reads again after the lifter picks a unit or answers a name.
    private func reread() {
        guard let current = reading else { return }
        let file = (try? HistoryFile.read(choice.text, unit: unit ?? .pounds)) ?? current.file
        let preview = HistoryImporter(context: context).preview(file, resolutions: resolutions)
        reading = Reading(file: file, preview: preview)
    }

    private func apply() {
        guard let reading else { return }
        let importer = HistoryImporter(context: context)
        let preview = reading.preview
        guard importer.apply(reading.file, fileName: choice.fileName, resolutions: resolutions) != nil else {
            onDone()
            return
        }
        imported = ImportDone(source: reading.file.source, summary: preview.summary, starting: preview.starting)
    }
}
