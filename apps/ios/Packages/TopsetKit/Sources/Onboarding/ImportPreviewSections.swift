import DesignSystem
import Store
import SwiftUI

/// The preview's sections: where the file came from, the unit when the file
/// can't tell, each main lift's starting e1RM, and how names matched.
struct ImportPreviewSections: View {
    let fileName: String
    let file: HistoryFile
    let preview: HistoryImporter.Preview
    let needsUnit: Bool
    @Binding var unit: HistoryFile.Unit?
    let onCheck: () -> Void

    var body: some View {
        SceneSection(
            SceneCard(
                preview.starting.first?.exerciseID ?? "barbell-row",
                title: Text("^[\(preview.summary.workouts) workout](inflect: true) to bring in"),
                detail: Text(Self.span(preview.summary)), size: .strip))
        Section {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("From \(file.source.title)").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(Self.span(preview.summary)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            } icon: {
                ImportSourceTile(file.source, size: 44)
            }
        } header: {
            SectionLabel(verbatim: fileName)
        }
        if needsUnit { unitSection }
        if !(needsUnit && unit == nil), !preview.starting.isEmpty { startingSection }
        namesSection
    }

    private var unitSection: some View {
        Section {
            Picker("Weights in this file", selection: $unit) {
                Text("Pounds").tag(HistoryFile.Unit?.some(.pounds))
                Text("Kilograms").tag(HistoryFile.Unit?.some(.kilograms))
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)
        } header: {
            SectionLabel("Which unit did \(file.source.title) use?")
        } footer: {
            Text("\(file.source.title)'s file doesn't say.")
        }
    }

    private var startingSection: some View {
        Section {
            ForEach(preview.starting) { ImportStartingRow(number: $0, showsSet: true) }
        } header: {
            SectionLabel("Your starting numbers")
        } footer: {
            Text("Each number comes from your best recent set, out of \(preview.summary.sets) sets in all.")
        }
    }

    private var namesSection: some View {
        Section {
            LabeledContent("Exercises") {
                Text("\(preview.matched) matched").foregroundStyle(Palette.statusUp)
            }
            if !preview.checks.isEmpty {
                Button(action: onCheck) {
                    LabeledContent {
                        Image(systemName: "chevron.right").foregroundStyle(Palette.ink3)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(preview.checks.count) names to check").foregroundStyle(Palette.ink)
                            Text("Best guesses are filled in").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    }
                }
            }
            if !preview.newExercises.isEmpty {
                LabeledContent("New exercises", value: preview.newExercises.count.formatted())
            }
        } header: {
            SectionLabel("In this file")
        } footer: {
            Text(Self.leftOut(preview))
        }
    }

    /// "412 workouts · Jan 2024 to Dec 2026".
    static func span(_ summary: HistoryFile.Summary) -> String {
        guard summary.workouts > 0 else { return String(localized: "No workouts") }
        return String(localized: "\(summary.workouts) workouts · \(summary.monthSpan)")
    }

    /// "6 workouts are already here and stay as they are. 38 timed or distance rows are left out."
    static func leftOut(_ preview: HistoryImporter.Preview) -> String {
        var parts: [String] = []
        if preview.duplicates > 0 {
            parts.append(String(localized: "\(preview.duplicates) workouts are already here and stay as they are."))
        }
        if preview.summary.skippedRows > 0 {
            parts.append(String(localized: "\(preview.summary.skippedRows) timed or distance rows are left out."))
        }
        return parts.joined(separator: " ")
    }
}
