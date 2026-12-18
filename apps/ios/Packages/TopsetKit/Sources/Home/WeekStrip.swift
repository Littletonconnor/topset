import DesignSystem
import Store
import SwiftUI

/// This week at the top of Home, on the page itself rather than in a card, so
/// it reads as part of the screen the way Fitness and Calendar draw a week.
/// Seven discs, each with its day's letter: filled for a day lifted, a blue
/// ring for today, a grey ring for a day the program plans. A planned day that
/// passed without a workout keeps its ring and dims, with nothing red, so a
/// missed day reads as what happened rather than a failure. Under the days one
/// line holds the count and its verdict. No title, date range or key: the days
/// say all three, and VoiceOver says the week in words. A tap opens History.
struct WeekStrip: View {
    /// Worked out when Home's data is built, never in `body`.
    let week: WeekPlan
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: Space.s3) {
                HStack(spacing: 0) {
                    ForEach(week.days) { day in
                        DayDisc(day: day).frame(maxWidth: .infinity)
                    }
                }
                summary
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(week.spoken))
        .accessibilityHint(Text("Opens History"))
        .accessibilityAddTraits(.isButton)
    }

    private var summary: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s1) {
                count
                Text(verbatim: "·").font(.topsetBody).foregroundStyle(Palette.ink3)
                VerdictText(verdict: week.verdict, font: .topsetBody.weight(.semibold))
            }
            VStack(alignment: .leading, spacing: 2) {
                count
                VerdictText(verdict: week.verdict, font: .topsetBody.weight(.semibold))
            }
        }
    }

    private var count: some View {
        let number = Text(verbatim: week.count).fontWeight(.semibold).foregroundStyle(Palette.ink)
        return Text("\(number) this week")
            .font(.topsetBody)
            .foregroundStyle(Palette.ink2)
            .lineLimit(1)
    }
}

/// One day's disc with its letter. The disc never outgrows its seventh of the
/// row, so seven fit at every text size.
private struct DayDisc: View {
    let day: WeekPlan.Day
    @ScaledMetric(relativeTo: .body) private var diameter: CGFloat = 44

    var body: some View {
        let size = min(diameter, 48)
        Text(verbatim: day.letter)
            .font(.topsetBody.weight(.semibold))
            .minimumScaleFactor(0.7)
            .lineLimit(1)
            .foregroundStyle(colour)
            .frame(width: size, height: size)
            .background { Circle().fill(fill) }
            .overlay {
                if !day.lifted, day.isToday {
                    Circle().strokeBorder(Palette.accentText, lineWidth: 2.5)
                } else if !day.lifted, day.planned {
                    Circle().strokeBorder(Palette.track, lineWidth: 2)
                }
            }
            .overlay {
                if day.isToday, day.lifted { Circle().strokeBorder(Palette.accentText, lineWidth: 2.5).padding(-5) }
            }
    }

    private var ahead: Bool { day.planned && !day.past }

    private var fill: Color {
        if day.lifted { return Palette.accent }
        return ahead && !day.isToday ? Palette.surface1 : Color.clear
    }

    private var colour: Color {
        if day.lifted { return Palette.onAccent }
        return day.isToday || ahead ? Palette.ink : Palette.ink3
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
    /// "1 of 4", or "2 days" with nothing planned; the line under the days adds "this week".
    let count: String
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
            count = String(localized: "\(lifted) of \(target)")
        } else {
            count = lifted == 1 ? String(localized: "1 day") : String(localized: "\(lifted) days")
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
