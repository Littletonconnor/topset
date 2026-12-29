import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A lift's workouts, newest first: the sets, the day and how hard they were under them, and what moved since the
/// workout before, over a new best. Time off of three weeks or more sits between two rows.
struct SessionRows: View {
    /// One session as a row shows it, worked out once.
    nonisolated struct Row: Hashable, Identifiable, Sendable {
        let id: String
        let date: Date
        /// Nil for a friend whose weights are yet to show.
        let line: SetLine?
        /// Nil when there is nothing to compare by.
        let change: SessionChange?
        /// Weeks off before this session, three or more; nil otherwise.
        let weeksOff: Int?
        /// It beat the six months before it.
        var isBest = false
        /// The lift's own number that day, for the size of its plate; nil when the day logged none.
        var value: Double?
    }

    let rows: [Row]
    /// "All 56 workouts", as a last row; nil when these are all of them.
    var more: String?
    var onMore: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 {
                    if let weeks = rows[index - 1].weeksOff { offRow(weeks) } else { divider }
                }
                rowView(row)
            }
            if let more {
                divider
                LinkRow(title: more, action: onMore)
            }
        }
        .cardSurface()
    }

    private var divider: some View {
        Divider().overlay(Palette.separator).padding(.leading, Space.s4)
    }

    private func rowView(_ row: Row) -> some View {
        SideBySide(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                if let line = row.line {
                    SetLineView(line: line, showsEffort: false)
                    Text(verbatim: Self.detail(row))
                        .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                } else {
                    Text(verbatim: Self.detail(row)).font(.topsetBody).foregroundStyle(Palette.ink)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } trailing: {
            VStack(alignment: .trailing, spacing: 2) {
                if let change = row.change { ChangeLabel(change: change) }
                if row.isBest { NewBestMark() }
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

    /// "Wed, Dec 23 · RPE 8", with "Today" for today and the year for another one.
    static func detail(_ row: Row, now: Date = .now, calendar: Calendar = .current) -> String {
        let style = Date.FormatStyle.dateTime.weekday(.abbreviated).month(.abbreviated).day()
        let isThisYear = calendar.isDate(row.date, equalTo: now, toGranularity: .year)
        let day =
            calendar.isDate(row.date, inSameDayAs: now)
            ? String(localized: "Today") : row.date.formatted(isThisYear ? style : style.year())
        return [day, row.line?.effort].compactMap(\.self).joined(separator: " · ")
    }
}

nonisolated extension SessionRows {
    /// Every session as a row, newest first, each compared with the one before it.
    static func rows(_ history: ExerciseHistory, exerciseID: String) -> [Row] {
        let sessions = history.sessions
        let exercise = Catalog.exercise(exerciseID)
        let tracking = exercise?.tracking ?? .weightReps
        let columns = DaySummary.measuredColumns(exerciseID, sets: sessions.flatMap(\.sets))
        let measure = LiftMeasure(history, bodyweight: exercise?.loadingType == .bodyweight)
        let value = { (session: ExerciseHistory.Session) in measure.value(session, best: history.best) }
        let bests = history.newBests(value, lessIsBetter: measure.lessIsBetter)
        return sessions.enumerated().map { index, session in
            let before = index + 1 < sessions.count ? sessions[index + 1] : nil
            return Row(
                id: session.id, date: session.date, line: SetLine(session.sets, columns: columns),
                change: SessionChange.between(
                    session.sets, before?.sets, measure: SessionChange.measure(history, tracking: tracking),
                    assisted: history.isAssisted),
                weeksOff: weeksOff(session.date, since: before?.date), isBest: bests.contains(session.id),
                value: value(session))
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
