import DesignSystem
import Store
import SwiftUI

/// This week at the top of Home, on the page itself rather than in a card, so
/// it reads as part of the screen the way Fitness and Calendar draw a week.
/// Seven discs from DesignSystem's `WeekRow`, the same row Workout complete
/// draws. Nothing else: no title, count, verdict, date range or key. The discs
/// say it at a glance, VoiceOver says the week, count and verdict in words,
/// and a tap opens the calendar on this month.
struct WeekStrip: View {
    /// Worked out when Home's data is built, never in `body`.
    let week: WeekPlan
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            WeekRow(days: week.days.map(\.disc))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(week.spoken))
        .accessibilityHint(Text("Opens the calendar"))
        .accessibilityAddTraits(.isButton)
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
        var lifted: Bool
        let planned: Bool
        var id: Date { date }
        var disc: WeekRowDay {
            WeekRowDay(date: date, letter: letter, isToday: isToday, past: past, lifted: lifted, planned: planned)
        }
    }

    let days: [Day]
    /// Days lifted this week; two workouts on one day count once.
    let lifted: Int
    /// The days the program plans this week, by date; empty with no program, on any days, or before it starts.
    let planned: Set<Date>
    /// Said after the count to VoiceOver: "On track", "2 to go".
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
        // A run fills its circle, but none of the program's days.
        let counted = days.map { day in
            guard day.lifted, data.cardioOnly.contains(LocalDate.string(for: day.date)) else { return day }
            var day = day
            day.lifted = false
            return day
        }
        let lifted = counted.count(where: \.lifted)
        let target = data.anyDays?.of ?? (planned.isEmpty ? nil : planned.count)
        self.days = days
        self.planned = planned
        self.lifted = lifted
        verdict = Self.verdict(data: data, days: counted, lifted: lifted, target: target)
        let missed = counted.count { $0.planned && $0.past && !$0.lifted }
        var words =
            target.map { "\(lifted) of \($0) days lifted this week" }
            ?? "\(lifted) \(lifted == 1 ? "day" : "days") lifted this week"
        if missed > 0 { words += ", \(missed) planned \(missed == 1 ? "day" : "days") missed" }
        spoken = words + ". " + verdict.words
    }

    /// "2 to go · 5 days left"; orange only once the days left can't fit the sessions left.
    static func verdict(_ week: AnyDaysWeek) -> Verdict {
        let left = week.of - week.done
        guard left > 0 else { return .up("Week done") }
        let days = week.daysLeft == 1 ? "1 day left" : "\(week.daysLeft) days left"
        return left > week.daysLeft ? .attention("\(left) to go · \(days)") : .neutral("\(left) to go · \(days)")
    }

    /// On track while every planned day so far was lifted; the count still to
    /// go otherwise. Orange only once the days left can't hold what's left.
    private static func verdict(data: HomeData, days: [Day], lifted: Int, target: Int?) -> Verdict {
        if let starts = data.program?.startsOn {
            return .neutral("Plan starts \(starts.formatted(.dateTime.weekday(.abbreviated)))")
        }
        if let anyDays = data.anyDays { return Self.verdict(anyDays) }
        guard let target else { return .neutral(lifted == 0 ? "Lift any day" : "Lifted this week") }
        let left = target - lifted
        if left <= 0 { return .up("Week done") }
        let missed = days.contains { $0.planned && $0.past && !$0.lifted }
        if lifted == 0, !missed, days.first(where: \.planned)?.isToday == true { return .neutral("First one today") }
        let daysLeft = days.count { !$0.past }
        if left > daysLeft { return .attention("\(left) to go · \(daysLeft) \(daysLeft == 1 ? "day" : "days") left") }
        return missed ? .neutral("\(left) to go") : .up("On track")
    }
}
