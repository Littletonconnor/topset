import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// The active program: where you are in it and what's next.
struct CurrentProgramRow: View {
    let program: Program

    var body: some View {
        let plan = program.current?.plan
        let calendar = program.calendar
        VStack(alignment: .leading, spacing: Space.s1) {
            if let calendar {
                SectionLabel(verbatim: Self.position(calendar), accent: true)
            }
            Text(verbatim: program.name).font(.topsetTitle2).foregroundStyle(Palette.ink)
            if let plan {
                Text(verbatim: Self.nextText(plan, calendar: calendar))
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Text(verbatim: originLine).font(.topsetFootnote).foregroundStyle(Palette.ink3)
            if let calendar, calendar.hasStarted() {
                progress(week: calendar.currentWeek(), of: calendar.weeks)
                    .padding(.top, Space.s2)
            }
        }
        .padding(.vertical, Space.s2)
    }

    /// "Built by Claude · version 5": who made it and how many times it changed.
    private var originLine: String {
        program.current.map { "\(program.originText) · version \($0.number)" } ?? program.originText
    }

    /// "4 days a week · next: Push A today", or "5 days a week · first: Push on Mon"
    /// before the program begins, so a day is never "today" ahead of its start.
    static func nextText(_ plan: ProgramSpec, calendar: ProgramCalendar?, now: Date = .now) -> String {
        let days = "\(plan.days.count) day\(plan.days.count == 1 ? "" : "s") a week"
        guard let calendar else { return days }
        guard calendar.hasStarted(now: now) else {
            guard let first = ProgramCalendar.day(for: calendar.start, in: plan.days, calendar: calendar) else {
                return days
            }
            return "\(days) · first: \(first.name)\(first.weekday.map { " on \($0.name)" } ?? "")"
        }
        guard let next = ProgramCalendar.day(for: now, in: plan.days, calendar: calendar) else { return days }
        let today = next.weekday == calendar.weekday(of: now)
        return "\(days) · next: \(next.name)\(today ? " today" : next.weekday.map { " \($0.name)" } ?? "")"
    }

    /// A thin blue bar: how far through the program this week is.
    private func progress(week: Int, of weeks: Int) -> some View {
        let fraction = weeks > 0 ? min(1, max(0, (Double(week) - 0.5) / Double(weeks))) : 0
        return Capsule()
            .fill(Palette.fillControl)
            .frame(height: 4)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule().fill(Palette.accentText).frame(width: proxy.size.width * fraction)
                }
            }
            .accessibilityHidden(true)
    }

    /// "Current · week 4 of 8", or "Starts Mon 14 Dec" before it begins.
    static func position(_ calendar: ProgramCalendar, now: Date = .now) -> String {
        guard calendar.hasStarted(now: now) else {
            return "Starts \(calendar.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))"
        }
        return "Current · week \(calendar.currentWeek(now: now)) of \(calendar.weeks)"
    }
}
