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
    /// Why the file brings nothing in, once a read has failed.
    @State private var problem: HistoryFile.Problem?
    @State private var resolutions: [String: String] = [:]
    @State private var checking = false
    @State private var checked = false
    @State private var imported: ImportDone?
    @State private var importing = false
    /// The database's part of the preview, read once; previews are built from it off the main thread.
    @State private var snapshot: HistoryImporter.Snapshot?
    @State private var lastRead: ReadKey?

    typealias Unit = HistoryFile.Unit
    typealias Preview = HistoryImporter.Preview

    struct Reading {
        var file: HistoryFile
        var preview: HistoryImporter.Preview
    }

    var body: some View {
        Group {
            if let problem {
                ImportProblemView(
                    title: Self.title(problem), detail: Self.detail(problem),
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
        .task(id: ReadKey(unit: unit, resolutions: resolutions)) {
            await read(ReadKey(unit: unit, resolutions: resolutions))
        }
        .navigationDestination(isPresented: $checking) {
            if let reading {
                ImportNamesScreen(
                    source: reading.file.source, checks: reading.preview.checks,
                    newExercises: reading.preview.newExercises, matched: reading.preview.matched,
                    workouts: reading.preview.summary.workouts, resolutions: $resolutions, importing: importing,
                    onImport: { apply() }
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
                    PrimaryButton("Import \(preview.summary.workouts) workouts") { apply() }.working(importing)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
    }

    /// What a read depends on: a new unit or answer reads the preview again.
    private struct ReadKey: Equatable {
        var unit: HistoryFile.Unit?
        var resolutions: [String: String]
    }

    /// Reads the file and builds the preview off the main thread. The first
    /// read also settles the unit: the header's, else the loads', else the
    /// phone's history, else the lifter's answer.
    private func read(_ key: ReadKey) async {
        guard problem == nil, key != lastRead else { return }
        let data = choice.data
        let resolutions = key.resolutions
        if let snapshot, let current = reading?.file {
            let unit = key.unit ?? .pounds
            let (file, preview) = await Task.detached(priority: .userInitiated) {
                let file = (try? HistoryFile.read(data, unit: unit)) ?? current
                return (file, HistoryImporter.preview(file, resolutions: resolutions, snapshot: snapshot))
            }.value
            guard !Task.isCancelled else { return }
            reading = Reading(file: file, preview: preview)
            lastRead = key
            return
        }
        let taken = HistoryImporter(context: context).snapshot()
        let first = await Task.detached(priority: .userInitiated) {
            () -> Result<(HistoryFile, Preview, Unit?), HistoryFile.Problem> in
            // A file that is not an export is part of normal use: the screen says so, nothing is reported.
            let file: HistoryFile
            switch Result(catching: { () throws(HistoryFile.Problem) in try HistoryFile.read(data) }) {
            case .success(let read): file = read
            case .failure(let problem): return .failure(problem)
            }
            let unit: Unit? =
                file.needsUnit ? file.unitFromLoads ?? HistoryImporter.unitFromHistory(file, snapshot: taken) : .pounds
            let settled = unit == .kilograms ? (try? HistoryFile.read(data, unit: .kilograms)) ?? file : file
            return .success(
                (settled, HistoryImporter.preview(settled, resolutions: resolutions, snapshot: taken), unit))
        }.value
        let read: (HistoryFile, Preview, Unit?)
        switch first {
        case .success(let value): read = value
        case .failure(let error):
            problem = error
            return
        }
        let (file, preview, unit) = read
        snapshot = taken
        needsUnit = file.needsUnit
        lastRead = ReadKey(unit: unit, resolutions: resolutions)
        self.unit = unit
        reading = Reading(file: file, preview: preview)
    }

    /// Writes the import off the main thread; the button shows it's working meanwhile.
    private func apply() {
        guard let reading, !importing else { return }
        importing = true
        let preview = reading.preview
        Task {
            let batch = await HistoryImporter(context: context).importInBackground(
                reading.file, fileName: choice.fileName, resolutions: resolutions)
            importing = false
            guard batch != nil else {
                onDone()
                return
            }
            imported = ImportDone(source: reading.file.source, summary: preview.summary, starting: preview.starting)
        }
    }
}
