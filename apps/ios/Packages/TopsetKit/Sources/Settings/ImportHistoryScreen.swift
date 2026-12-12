import DesignSystem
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
                        Text("Import a file").fontWeight(.semibold).foregroundStyle(Palette.accentText)
                    }
                }
            } footer: {
                Text("From MacroFactor, Strong, Hevy, Fitbod, or a CSV with a row per set.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Import history")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Undo this import?", isPresented: .init(get: { undoing != nil }, set: { if !$0 { undoing = nil } }),
            titleVisibility: .visible, presenting: undoing
        ) { batch in
            Button("Remove \(batch.workoutCount) workouts", role: .destructive) {
                HistoryImporter(context: context).undo(batch)
            }
        } message: { _ in
            Text("They leave this phone and your AI's view. Workouts you logged in Topset stay.")
        }
    }

    private func row(_ batch: ImportBatch) -> some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: String(localized: "\(batch.source.title) · \(batch.workoutCount) workouts"))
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
        }
    }

    /// "Today · Jan 2024 to Dec 2026", "11 Dec · Mar 2022 to Dec 2023".
    static func detail(_ batch: ImportBatch, now: Date, calendar: Calendar = .current) -> String {
        let when =
            calendar.isDate(batch.importedAt, inSameDayAs: now)
            ? String(localized: "Today") : batch.importedAt.formatted(.dateTime.day().month(.abbreviated))
        return "\(when) · \(span(first: batch.firstDate, last: batch.lastDate))"
    }

    /// "2024-01-08" and "2026-12-11" as "Jan 2024 to Dec 2026"; one month reads once.
    static func span(first: String, last: String) -> String {
        let from = monthYear(first)
        let to = monthYear(last)
        return from == to ? from : String(localized: "\(from) to \(to)")
    }

    private static func monthYear(_ day: String) -> String {
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.timeZone = TimeZone(identifier: "UTC")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: day) else { return day }
        var style = Date.FormatStyle.dateTime.month(.abbreviated).year()
        style.timeZone = TimeZone(identifier: "UTC") ?? .current
        return date.formatted(style)
    }
}
