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
    @State private var sessions: [ExerciseHistory.Session] = []

    var body: some View {
        Group {
            if let exerciseID = Self.exerciseID(record), !sessions.isEmpty {
                Section("The sessions behind this") {
                    ForEach(sessions) { session in
                        Button {
                            onOpen(exerciseID, LocalDate.string(for: session.date))
                        } label: {
                            row(session, name: Catalog.name(exerciseID))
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
            sessions = Self.pick(history.sessions, in: record.figures.first?.period)
        }
    }

    private func row(_ session: ExerciseHistory.Session, name: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: "\(name) · \(session.date.formatted(.dateTime.month(.abbreviated).day()))")
                .font(.topsetCallout).foregroundStyle(Palette.ink2)
            Spacer()
            Text(verbatim: session.text).font(.topsetCallout).monospacedDigit()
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
