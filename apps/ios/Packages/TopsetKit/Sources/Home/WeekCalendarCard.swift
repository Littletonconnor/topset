import DesignSystem
import Store
import SwiftUI

/// This week at the top of Home: how many days the lifter lifted, against the
/// days the program plans, and which were which. Each day is a disc with its
/// date: filled for a day lifted, a dot under it for a day the program plans,
/// a ring for today and for planned days still ahead. A planned day that has
/// passed without a workout keeps its dot and dims, with nothing red, so a
/// missed day reads as what happened rather than a failure. A tap opens History.
struct WeekCalendarCard: View {
    /// Worked out when Home's data is built, never in `body`.
    let week: WeekPlan
    /// "Dec 14 – 20".
    let range: String?
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            Card {
                VStack(alignment: .leading, spacing: Space.s3) {
                    header
                    days
                    if !week.planned.isEmpty { legend }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(week.spoken))
        .accessibilityHint(Text("Opens History"))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: Space.s1) {
                Text("This week").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                if let range {
                    Text(verbatim: range).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(1)
                }
                Chevron()
            }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    count
                    Spacer(minLength: Space.s2)
                    VerdictText(verdict: week.verdict)
                }
                VStack(alignment: .leading, spacing: 2) {
                    count
                    VerdictText(verdict: week.verdict)
                }
            }
        }
    }

    private var count: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(verbatim: "\(week.lifted)").numberStyle(.lg).foregroundStyle(Palette.ink)
            Text(verbatim: week.unit).font(.topsetCallout).foregroundStyle(Palette.ink2)
        }
    }

    private var days: some View {
        HStack(spacing: 0) {
            ForEach(week.days) { day in
                VStack(spacing: 6) {
                    Text(verbatim: day.letter).font(.topsetMicro)
                        .foregroundStyle(day.isToday ? Palette.ink : Palette.ink2)
                    CalendarDisc(day: day)
                    Circle().fill(day.planned ? Palette.ink2 : Color.clear).frame(width: 5, height: 5)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var legend: some View {
        HStack(spacing: Space.s4) {
            Label {
                Text("Lifted")
            } icon: {
                Circle().fill(Palette.accent).frame(width: 9, height: 9)
            }
            Label {
                Text("Planned")
            } icon: {
                Circle().fill(Palette.ink2).frame(width: 5, height: 5)
            }
        }
        .labelStyle(LegendLabelStyle())
        .font(.topsetFootnote)
        .foregroundStyle(Palette.ink2)
        .accessibilityHidden(true)
    }
}

/// A dot and a word, tight together, for the calendar's legend.
private struct LegendLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon
            configuration.title
        }
    }
}

/// One day's disc with its date. The disc never outgrows its seventh of the
/// row, so seven fit at every text size.
private struct CalendarDisc: View {
    let day: WeekPlan.Day
    @ScaledMetric(relativeTo: .body) private var diameter: CGFloat = 36

    var body: some View {
        let size = min(diameter, 44)
        ZStack {
            Circle().fill(day.lifted ? Palette.accent : Color.clear)
            if !day.lifted, day.isToday {
                Circle().strokeBorder(Palette.accentText, lineWidth: 2.25)
            } else if !day.lifted, day.planned, !day.past {
                Circle().strokeBorder(Palette.track, lineWidth: 1.75)
            }
            Text(verbatim: "\(day.number)")
                .font(.topsetCallout.weight(day.isToday || day.lifted ? .semibold : .regular))
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .foregroundStyle(colour)
        }
        .frame(width: size, height: size)
        .overlay {
            if day.isToday, day.lifted { Circle().strokeBorder(Palette.accentText, lineWidth: 2).padding(-4) }
        }
    }

    private var colour: Color {
        if day.lifted { return Palette.onAccent }
        if day.isToday { return Palette.ink }
        if day.past { return Palette.ink2 }
        return day.planned ? Palette.ink : Palette.ink2
    }
}

/// The week the calendar draws, worked out from Home's data: each day lifted
/// or not and planned or not, the count and its verdict.
struct WeekPlan: Equatable {
    struct Day: Identifiable, Equatable {
        let date: Date
        let letter: String
        let number: Int
        let isToday: Bool
        let past: Bool
        let lifted: Bool
        let planned: Bool
        var id: Date { date }
    }

    let days: [Day]
    /// Days lifted this week; two workouts on one day count once.
    let lifted: Int
    /// The days the program plans this week, by date; empty with no program, on any days, or before it starts.
    let planned: Set<Date>
    /// "of 4 days", or "days" with nothing planned.
    let unit: String
    let verdict: Verdict
    let spoken: String

    init(data: HomeData) {
        let week = WeekDays(containing: data.now, trainedOn: data.liftedOn)
        let today = Calendar.iso.startOfDay(for: data.now)
        var planned: Set<Date> = []
        let days = week.days.enumerated().map { index, day in
            let isPlanned = data.plannedWeekdays.contains(index + 1)
            if isPlanned { planned.insert(day.date) }
            return Day(
                date: day.date, letter: day.letter, number: day.number, isToday: day.isToday,
                past: day.date < today, lifted: day.trained, planned: isPlanned)
        }
        let lifted = days.count(where: \.lifted)
        let target = data.anyDays?.of ?? (planned.isEmpty ? nil : planned.count)
        self.days = days
        self.planned = planned
        self.lifted = lifted
        if let target {
            unit = target == 1 ? String(localized: "of 1 day") : String(localized: "of \(target) days")
        } else {
            unit = lifted == 1 ? String(localized: "day") : String(localized: "days")
        }
        verdict = Self.verdict(data: data, days: days, lifted: lifted, target: target)
        let missed = days.count { $0.planned && $0.past && !$0.lifted }
        var words = target.map { "\(lifted) of \($0) days lifted this week" } ?? "\(lifted) days lifted this week"
        if missed > 0 { words += ", \(missed) planned \(missed == 1 ? "day" : "days") missed" }
        spoken = words
    }

    /// On track while every planned day so far was lifted; the count still to
    /// go otherwise. Orange only once the days left can't hold what's left.
    private static func verdict(data: HomeData, days: [Day], lifted: Int, target: Int?) -> Verdict {
        if let starts = data.program?.startsOn {
            return .neutral("Plan starts \(starts.formatted(.dateTime.weekday(.abbreviated)))")
        }
        if let anyDays = data.anyDays { return WeekWidget.verdict(anyDays) }
        guard let target else { return .neutral(lifted == 0 ? "Lift any day" : "Lifted this week") }
        let left = target - lifted
        if left <= 0 { return .up("Week done") }
        let missed = days.contains { $0.planned && $0.past && !$0.lifted }
        if lifted == 0, !missed, days.first(where: \.planned)?.isToday == true { return .neutral("First one today") }
        let daysLeft = days.count { !$0.past }
        if left > daysLeft { return .attention("\(left) to go · \(daysLeft) days left") }
        return missed ? .neutral("\(left) to go") : .up("On track")
    }
}
