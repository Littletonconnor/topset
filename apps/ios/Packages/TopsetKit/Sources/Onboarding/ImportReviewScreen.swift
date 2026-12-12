import DesignSystem
import Store
import SwiftData
import SwiftUI

/// What a picked file holds, before anything is written: the app it came
/// from, how many workouts and sets, the dates, and which exercise names are
/// new. Strong's export has no unit, so the lifter says which theirs used.
struct ImportReviewScreen: View {
    let choice: ImportChoice
    let onDone: () -> Void

    @Environment(\.modelContext) private var context
    @State private var unit: HistoryFile.Unit = .pounds
    /// The file read with the chosen unit, and what importing it would add.
    /// Read once per unit, not on every redraw.
    @State private var reading: (file: HistoryFile, preview: HistoryImporter.Preview)?
    @State private var read = false

    var body: some View {
        Form {
            if let reading {
                details(reading.file, reading.preview)
            } else if read {
                Section {
                    Text("Topset reads exports from Strong and Hevy, and CSV files with a row per set.")
                } header: {
                    SectionLabel(verbatim: choice.fileName)
                } footer: {
                    Text("This file isn't one of those. Export it again from the app, as CSV.")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Import")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: unit, initial: true) { reread() }
        .safeAreaBar(edge: .bottom) {
            if let reading, reading.preview.summary.workouts > 0 {
                PrimaryButton("Import \(reading.preview.summary.workouts) workouts") { apply(reading.file) }
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
            }
        }
    }

    @ViewBuilder
    private func details(_ file: HistoryFile, _ preview: HistoryImporter.Preview) -> some View {
        Section {
            LabeledContent("From", value: file.source.title)
            LabeledContent("Workouts", value: preview.summary.workouts.formatted())
            LabeledContent("Sets", value: preview.summary.sets.formatted())
            if preview.summary.workouts > 0 {
                LabeledContent("Dates", value: "\(preview.summary.firstDate) to \(preview.summary.lastDate)")
            }
        } header: {
            SectionLabel(verbatim: choice.fileName)
        } footer: {
            Text(Self.leftOut(preview))
        }
        if file.needsUnit {
            Section {
                Picker("Weights in this file", selection: $unit) {
                    Text("Pounds").tag(HistoryFile.Unit.pounds)
                    Text("Metric, converted to lb").tag(HistoryFile.Unit.kilograms)
                }
            } footer: {
                Text("This file doesn't name its unit. Pick the one your old app used.")
            }
        }
        if !preview.newExercises.isEmpty {
            Section {
                ForEach(preview.newExercises, id: \.self) { Text(verbatim: $0) }
            } header: {
                SectionLabel("New exercises")
            } footer: {
                Text("Topset doesn't know these names, so each becomes one of your own exercises.")
            }
        }
    }

    /// "Already here: 3 workouts. Left out: 12 timed or distance rows."
    private static func leftOut(_ preview: HistoryImporter.Preview) -> String {
        var parts: [String] = []
        if preview.duplicates > 0 {
            parts.append(String(localized: "\(preview.duplicates) workouts are already here and stay as they are."))
        }
        if preview.summary.skippedRows > 0 {
            parts.append(String(localized: "\(preview.summary.skippedRows) timed or distance rows are left out."))
        }
        return parts.joined(separator: " ")
    }

    private func reread() {
        reading = (try? HistoryFile.read(choice.text, unit: unit)).map { file in
            (file, HistoryImporter(context: context).preview(file))
        }
        read = true
    }

    private func apply(_ file: HistoryFile) {
        HistoryImporter(context: context).apply(file, fileName: choice.fileName)
        onDone()
    }
}
