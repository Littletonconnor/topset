import DesignSystem
import HistoryFiles
import Store
import SwiftData
import SwiftUI

/// You › Your data › Import history: every file brought in, newest first,
/// each with Undo, which removes its workouts here, on the server and from
/// your AI's view. Then a way to import another file.
struct ImportHistoryScreen: View {
    let onImport: () -> Void

    @Environment(\.modelContext) private var context
    @Query(HistoryImporter.history) private var batches: [ImportBatch]
    @State private var undoing: ImportBatch?

    var body: some View {
        Form {
            let imported = batches.reduce(0) { $0 + $1.workoutCount }
            SceneSection(
                SceneCard(
                    "front-rack-carry",
                    title: imported == 0
                        ? Text("Bring your history") : Text("^[\(imported) workout](inflect: true) brought in"),
                    detail: Text("Your bests and next weights start where you left off.")))
            if !batches.isEmpty {
                Section(label: "Imported") {
                    ForEach(batches) { batch in
                        row(batch)
                    }
                }
            }
            Section {
                Button(action: onImport) {
                    HStack(spacing: Space.s3) {
                        RowIcon("square.and.arrow.down")
                        Text("Bring workouts in").fontWeight(.semibold).foregroundStyle(.tint)
                    }
                }
            } footer: {
                Text(
                    "From MacroFactor, Strong, Hevy, Fitbod, a CSV with a row per set, or screenshots of any other app."
                )
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Import history")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ batch: ImportBatch) -> some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(batch.source.title) · ^[\(batch.workoutCount) workout](inflect: true)")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: Self.detail(batch, now: .now))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
            Button("Undo") { undoing = batch }
                .buttonStyle(.pill)
                .accessibilityLabel(Text("Undo the \(batch.source.title) import"))
                .confirmationDialog(
                    "Undo this import?",
                    isPresented: .init(get: { undoing?.id == batch.id }, set: { if !$0 { undoing = nil } }),
                    titleVisibility: .visible
                ) {
                    Button(Self.removeTitle(batch.workoutCount), role: .destructive) {
                        HistoryImporter(context: context).undo(batch)
                    }
                } message: {
                    Text("They leave this phone and your AI's view. Workouts you logged in Topset stay.")
                }
        }
    }

    static func removeTitle(_ workouts: Int) -> String {
        workouts == 1 ? String(localized: "Remove 1 workout") : String(localized: "Remove \(workouts) workouts")
    }

    /// "Today · Jan 2024 to Dec 2026", "11 Dec · Mar 2022 to Dec 2023".
    static func detail(_ batch: ImportBatch, now: Date, calendar: Calendar = .current) -> String {
        let when =
            calendar.isDate(batch.importedAt, inSameDayAs: now)
            ? String(localized: "Today") : batch.importedAt.formatted(.dateTime.day().month(.abbreviated))
        return "\(when) · \(HistoryFile.monthSpan(first: batch.firstDate, last: batch.lastDate))"
    }
}
