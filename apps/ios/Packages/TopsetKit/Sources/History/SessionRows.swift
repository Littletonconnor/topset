import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A lift's sessions, newest first: the date, weekday and what moved since
/// the session before on one line, then each weight on its own row with a
/// square per set and the RPE at the end. Time off of three weeks or more sits between two rows.
struct SessionRows: View {
    /// One session as a row shows it, worked out once.
    struct Row: Hashable, Identifiable {
        let id: String
        let date: Date
        /// Nil for a friend whose weights are yet to show.
        let line: SetLine?
        /// Nil when there is nothing to compare by.
        let change: SessionChange?
        /// Weeks off before this session, three or more; nil otherwise.
        let weeksOff: Int?
    }

    let rows: [Row]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 {
                    if let weeks = rows[index - 1].weeksOff {
                        offRow(weeks)
                    } else {
                        Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                    }
                }
                rowView(row)
            }
        }
        .cardSurface()
    }

    /// The date and what moved on one line, then the sets under it: one row
    /// per weight with a square per set (weight lifts), or the set line.
    private func rowView(_ row: Row) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                Text(row.date, format: .dateTime.month(.abbreviated).day())
                    .font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                Text(row.date, format: .dateTime.weekday(.abbreviated))
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                Spacer(minLength: Space.s2)
                if let change = row.change { ChangeLabel(change: change) }
            }
            if let line = row.line {
                if line.groups.allSatisfy({ $0.load != nil }) {
                    SetRowsView(line: line)
                } else {
                    SetLineView(line: line)
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }

    private func offRow(_ weeks: Int) -> some View {
        Text(verbatim: "\(weeks) weeks off")
            .font(.topsetFootnote.weight(.medium)).foregroundStyle(Palette.ink2)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Space.s2)
            .overlay(alignment: .top) { Divider().overlay(Palette.separator) }
            .overlay(alignment: .bottom) { Divider().overlay(Palette.separator) }
    }

    /// Every session as a row, newest first, each compared with the one before it.
    static func rows(_ history: ExerciseHistory, exerciseID: String) -> [Row] {
        let sessions = history.sessions
        let exercise = Catalog.exercise(exerciseID)
        let tracking = exercise?.tracking ?? .weightReps
        let columns = DaySummary.measuredColumns(exerciseID, sets: sessions.flatMap(\.sets))
        return sessions.enumerated().map { index, session in
            let before = index + 1 < sessions.count ? sessions[index + 1] : nil
            return Row(
                id: session.id, date: session.date, line: SetLine(session.sets, columns: columns),
                change: SessionChange.between(
                    session.sets, before?.sets, measure: SessionChange.measure(history, tracking: tracking),
                    assisted: history.isAssisted),
                weeksOff: weeksOff(session.date, since: before?.date))
        }
    }

    /// The workouts of a friend whose weights are yet to show: the same rows without the sets.
    static func rows(_ days: [FriendLift.PrivateDay]) -> [Row] {
        days.enumerated().map { index, day in
            Row(
                id: day.id, date: day.date, line: nil, change: day.change,
                weeksOff: weeksOff(day.date, since: index + 1 < days.count ? days[index + 1].date : nil))
        }
    }

    /// Whole weeks between two workouts, from three.
    private static func weeksOff(_ date: Date, since before: Date?) -> Int? {
        guard let before else { return nil }
        let weeks = Int(date.timeIntervalSince(before) / (7 * 86_400))
        return weeks >= 3 ? weeks : nil
    }
}

/// Every session of a lift, the lifter's own or a friend's, from "All 13 workouts".
struct SessionsScreen: View {
    let exerciseID: String
    let name: String
    let rows: [SessionRows.Row]
    /// Why a friend's rows have no weights.
    var note: String?

    var body: some View {
        ScrollView {
            SceneCard(exerciseID, title: Text("^[\(rows.count) workout](inflect: true)"), size: .strip)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            SessionRows(rows: rows)
                .padding(.horizontal, Space.s4)
            if let note {
                Text(verbatim: note)
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Space.s4 * 2)
                    .padding(.top, Space.s2)
            }
        }
        .contentMargins(.bottom, Space.s6, for: .scrollContent)
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: name))
        .navigationBarTitleDisplayMode(.inline)
    }
}
