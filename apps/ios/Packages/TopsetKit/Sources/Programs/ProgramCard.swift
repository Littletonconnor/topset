import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// The Programs tab's hero: the program running or about to start, where you
/// are in it, and what's next. It always answers "what do I do next".
struct ProgramCard: View {
    let program: Program
    /// Workouts finished in the last two weeks, so a day done, early or late,
    /// hands over to the next one.
    var logged: [LoggedDay] = []

    var body: some View {
        let plan = program.current?.plan
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: Space.s1) {
                if let calendar = program.calendar {
                    SectionLabel(verbatim: Self.eyebrow(calendar), accent: true)
                }
                Text(verbatim: program.name).font(.topsetTitle1).foregroundStyle(Palette.ink)
                Text(verbatim: meta).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            if let plan, let calendar = program.calendar {
                WeekBar(plan: plan, current: calendar.hasStarted() ? calendar.currentWeek() : nil)
                if let next = Self.next(
                    plan, calendar: calendar, log: ProgramLog(programID: program.id, logged: logged))
                {
                    nextRow(next, plan: plan)
                }
            }
        }
        .padding(.vertical, Space.s2)
    }

    /// "5 days a week · built by you · version 2".
    private var meta: String {
        let days = program.current?.plan.days.count ?? 0
        let version = program.current.map { " · version \($0.number)" } ?? ""
        return "\(days) day\(days == 1 ? "" : "s") a week · \(program.originText.lowercasedFirst)\(version)"
    }

    private func nextRow(_ next: Next, plan: ProgramSpec) -> some View {
        let count = next.day.prescriptions.count
        let minutes = PlanText.minutes(next.day, defaultRest: { Catalog.defaultRest($0) })
        return HStack(spacing: Space.s3) {
            DateTile(date: next.date, highlighted: Calendar.current.isDateInToday(next.date))
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: next.label).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: "\(count) exercise\(count == 1 ? "" : "s") · ~\(minutes) min")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(Space.s3)
        .background(Palette.fillControl, in: .rect(cornerRadius: Radius.lg))
    }

    struct Next: Equatable {
        let day: ProgramDay
        let date: Date
        /// "Pull · tomorrow", "Push · first day".
        let label: String
    }

    /// "Running · week 3 of 8", or "Starts Monday · in 2 days" before the first day.
    static func eyebrow(_ calendar: ProgramCalendar, now: Date = .now) -> String {
        guard calendar.hasStarted(now: now) else {
            let days =
                Calendar.current.dateComponents(
                    [.day], from: Calendar.current.startOfDay(for: now), to: calendar.firstDay
                ).day ?? 0
            let weekday = calendar.firstDay.formatted(.dateTime.weekday(.wide))
            let when = days == 1 ? "tomorrow" : "in \(days) days"
            return days >= 7
                ? "Starts \(calendar.firstDay.formatted(.dateTime.month(.abbreviated).day()))"
                : "Starts \(weekday) · \(when)"
        }
        return "Running · week \(calendar.currentWeek(now: now)) of \(calendar.weeks)"
    }

    /// The first day before the program starts; once running, today's day
    /// unless it is done this week, else the next planned day not yet done.
    static func next(
        _ plan: ProgramSpec, calendar: ProgramCalendar, log: ProgramLog, now: Date = .now
    ) -> Next? {
        guard calendar.hasStarted(now: now) else {
            return calendar.firstSession(in: plan.days).map {
                Next(day: $0.day, date: $0.date, label: "\($0.day.name) · first day")
            }
        }
        guard let next = calendar.upNext(plan.days, log: log, from: now) else { return nil }
        let today = calendar.startOfDay(now)
        let ahead = Calendar.current.dateComponents([.day], from: today, to: next.date).day ?? 0
        let when =
            switch ahead {
            case 0: "today"
            case 1: "tomorrow"
            case 2..<7: calendar.weekday(of: next.date).name
            default: next.date.formatted(.dateTime.month(.abbreviated).day())
            }
        return Next(day: next.day, date: next.date, label: "\(next.day.name) · \(when)")
    }
}

extension String {
    /// "Built by you" → "built by you", for the middle of a line.
    fileprivate var lowercasedFirst: String {
        prefix(1).lowercased() + dropFirst()
    }
}
