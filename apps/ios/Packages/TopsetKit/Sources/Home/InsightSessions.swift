import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// The sessions behind a finding about one lift: that lift's workouts in the
/// figures' period, newest first. Each row opens the lift on that day. Loads
/// off the main thread; a finding about anything else shows no section.
struct InsightSessions: View {
    let record: InsightRecord
    let onOpen: (_ exerciseID: String, _ day: String) -> Void

    @Environment(\.modelContext) private var context
    /// Built once in `.task`, so a redraw formats nothing.
    @State private var rows: [Row] = []

    /// One session as drawn: "Bench · Dec 14" and its sets.
    struct Row: Identifiable, Hashable {
        let id: String
        /// "2026-12-14", the day the row opens.
        let day: String
        let title: String
        let sets: String
    }

    var body: some View {
        Group {
            if let exerciseID = Self.exerciseID(record), !rows.isEmpty {
                Section("The workouts behind this") {
                    ForEach(rows) { row in
                        Button {
                            onOpen(exerciseID, row.day)
                        } label: {
                            label(row)
                        }
                        .tint(Palette.ink)
                    }
                }
            }
        }
        .task(id: record.id) {
            guard let exerciseID = Self.exerciseID(record) else { return }
            let history = await ExerciseHistoryQuery.load(exerciseID, from: context.container)
            guard !Task.isCancelled else { return }
            let name = Catalog.name(exerciseID)
            rows = Self.pick(history.sessions, in: record.figures.first?.period).map { session in
                Row(
                    id: session.id, day: LocalDate.string(for: session.date),
                    title: "\(name) · \(session.date.formatted(.dateTime.month(.abbreviated).day()))",
                    sets: session.text)
            }
        }
    }

    private func label(_ row: Row) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: row.title).font(.topsetCallout).foregroundStyle(Palette.ink2)
            Spacer()
            Text(verbatim: row.sets).font(.topsetCallout).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    /// The lift the finding is about, from its topic.
    static func exerciseID(_ record: InsightRecord) -> String? {
        record.topic.kind == "exercise" ? record.topic.id : nil
    }

    /// Sessions inside the period ("2026-11-24" to "2026-12-14"), newest
    /// first, at most `limit`; without a period, the latest `limit`.
    static func pick(
        _ sessions: [ExerciseHistory.Session], in period: InsightFigureRecord.Period?, limit: Int = 8
    ) -> [ExerciseHistory.Session] {
        let newest = sessions.sorted { $0.date > $1.date }
        guard let period else { return Array(newest.prefix(limit)) }
        let inside = newest.filter { session in
            let day = LocalDate.string(for: session.date)
            return day >= period.from && day <= period.to
        }
        return Array(inside.prefix(limit))
    }
}
