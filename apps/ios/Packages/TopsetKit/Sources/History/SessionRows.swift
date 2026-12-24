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
        let line: SetLine
        /// "100 × 6 @ 8", for the Top set tab.
        let top: String?
        let change: SessionChange
        /// Weeks off before this session, three or more; nil otherwise.
        let weeksOff: Int?
    }

    let rows: [Row]
    /// Only the top set, as the Top set tab reads.
    var topOnly = false
    /// "All 13 workouts", pushed when there are more rows than shown.
    var more: (label: String, total: Int)?
    var onMore: () -> Void = {}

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
            if let more {
                Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                Button(action: onMore) {
                    HStack {
                        Text(verbatim: more.label).foregroundStyle(.tint)
                        Spacer(minLength: Space.s2)
                        Chevron()
                    }
                    .font(.topsetBody)
                    .padding(.horizontal, Space.s4)
                    .frame(minHeight: HitTarget.min)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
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
                ChangeLabel(change: row.change)
            }
            if topOnly, let top = row.top {
                Text(verbatim: top)
                    .font(.system(.body, design: .rounded, weight: .semibold)).monospacedDigit()
                    .foregroundStyle(Palette.ink)
            } else if row.line.groups.allSatisfy({ $0.load != nil }) {
                SetRowsView(line: row.line)
            } else {
                SetLineView(line: row.line)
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
            let weeks = before.map { Int(session.date.timeIntervalSince($0.date) / (7 * 86_400)) }
            let top =
                history.isAssisted
                ? DaySummary.leastHelp(session.sets) : DaySummary.top(session.sets) ?? session.bestSet
            return Row(
                id: session.id, date: session.date, line: SetLine(session.sets, columns: columns),
                top: top.map(PersonalBest.setText),
                change: SessionChange.between(
                    session.sets, before?.sets, measure: SessionChange.measure(history, tracking: tracking),
                    assisted: history.isAssisted),
                weeksOff: weeks.flatMap { $0 >= 3 ? $0 : nil })
        }
    }
}

/// Every session of a lift, from "All 13 workouts".
struct SessionsScreen: View {
    let exerciseID: String
    let name: String
    let rows: [SessionRows.Row]

    var body: some View {
        ScrollView {
            SceneCard(exerciseID, title: Text("^[\(rows.count) workout](inflect: true)"), size: .strip)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            SessionRows(rows: rows)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: name))
        .navigationBarTitleDisplayMode(.inline)
    }
}
