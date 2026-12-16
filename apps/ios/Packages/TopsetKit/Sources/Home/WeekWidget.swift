import DesignSystem
import Store
import SwiftUI

/// Am I training enough? This week's sessions against the plan, as day
/// discs: filled for a day lifted, a ring for a day still planned, today
/// marked inside its own column. Before the program starts it counts
/// sessions only, so it never shows a plan that isn't running yet.
struct WeekWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: "This week", systemImage: "calendar", tint: Palette.accentText, size: size,
            corner: size == .small ? nil : data.weekRanges.first, verdict: verdict, opens: true
        ) {
            VStack(alignment: .leading, spacing: Space.s2) {
                if let anyDays = data.anyDays {
                    OrderDiscs(week: anyDays, diameter: size == .small ? 16 : 22).frame(maxHeight: .infinity)
                    WidgetNumber(value: "\(anyDays.done)", unit: "of \(anyDays.of)")
                } else {
                    WeekDiscs(data: data, offset: 0, diameter: size == .small ? 16 : 22)
                        .frame(maxHeight: .infinity)
                    count
                }
            }
        }
    }

    @ViewBuilder private var count: some View {
        if let planned = data.plannedThisWeek {
            WidgetNumber(value: "\(data.sessionsThisWeek)", unit: "of \(planned)")
        } else {
            WidgetNumber(
                value: "\(data.sessionsThisWeek)", unit: data.sessionsThisWeek == 1 ? "session" : "sessions")
        }
    }

    private var verdict: Verdict {
        if let starts = data.program?.startsOn {
            return .neutral("Plan starts \(starts.formatted(.dateTime.weekday(.abbreviated)))")
        }
        if let anyDays = data.anyDays { return Self.verdict(anyDays) }
        guard let planned = data.plannedThisWeek, planned > 0 else { return .neutral("Lifted this week") }
        let left = planned - data.sessionsThisWeek
        return left <= 0 ? .up("Week done") : .neutral("\(left) to go")
    }
}

extension WeekWidget {
    /// "2 to go · 5 days left"; orange only once the days left can't fit the sessions left.
    static func verdict(_ week: AnyDaysWeek) -> Verdict {
        let left = week.of - week.done
        guard left > 0 else { return .up("Week done") }
        let days = week.daysLeft == 1 ? "1 day left" : "\(week.daysLeft) days left"
        return left > week.daysLeft ? .attention("\(left) to go · \(days)") : .neutral("\(left) to go · \(days)")
    }
}

/// A program on any days: one disc per day of the split, numbered, filled in
/// the order they're done. No weekdays, so nothing reads as missed mid-week.
struct OrderDiscs: View {
    let week: AnyDaysWeek
    var diameter: CGFloat = 16

    var body: some View {
        HStack(spacing: 0) {
            ForEach(1...max(1, week.of), id: \.self) { place in
                VStack(spacing: 5) {
                    Text(verbatim: "\(place)").font(.topsetMicro).foregroundStyle(Palette.ink2)
                    ZStack {
                        Circle().fill(place <= week.done ? Palette.accent : Color.clear)
                        if place <= week.done {
                            Image(systemName: "checkmark").font(.caption2.weight(.bold)).imageScale(.small)
                                .foregroundStyle(Palette.onAccent)
                        } else {
                            Circle().strokeBorder(
                                place == week.done + 1 ? Palette.accentText : Palette.track,
                                lineWidth: place == week.done + 1 ? 2.25 : 1.75)
                        }
                    }
                    .frame(width: diameter, height: diameter)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(week.done) of \(week.of) done this week")
    }
}

/// One simple week. Filled is a day lifted; ‹ and › page back; a tap opens
/// History. Never lift or program names, so long names can't crowd it.
struct CalendarWidget: View {
    let data: HomeData
    let size: WidgetSizeClass
    let onOpen: () -> Void
    @State private var offset = 0

    var body: some View {
        WidgetTile(
            label: title, systemImage: "calendar", tint: Palette.accentText, size: size,
            corner: size == .small ? range : nil, verdict: verdict
        ) {
            VStack(alignment: .leading, spacing: Space.s2) {
                if size == .large {
                    ForEach((0..<4).reversed(), id: \.self) { back in
                        WeekDiscs(data: data, offset: offset - back, diameter: 30, letters: back == 3, numbers: true)
                    }
                } else {
                    WeekDiscs(data: data, offset: offset, diameter: size == .small ? 16 : 34, numbers: size != .small)
                }
            }
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            .onTapGesture(perform: onOpen)
        }
        .overlay(alignment: .topTrailing) { if size != .small { pager } }
    }

    private var shown: Date { Calendar.iso.date(byAdding: .weekOfYear, value: offset, to: data.now) ?? data.now }

    private var range: String? { data.weekRanges.indices.contains(-offset) ? data.weekRanges[-offset] : nil }

    private var title: String { offset == 0 ? "Calendar" : range ?? "" }

    private var verdict: Verdict {
        let week = WeekDays(containing: shown, trainedOn: data.liftedOn)
        let lifted = week.days.count(where: \.trained)
        return .neutral(lifted == 1 ? "1 day lifted" : "\(lifted) days lifted")
    }

    private var pager: some View {
        HStack(spacing: Space.s2) {
            Button("Earlier week", systemImage: "chevron.left") { offset -= 1 }.disabled(offset <= -11)
            Button("Later week", systemImage: "chevron.right") { offset += 1 }.disabled(offset >= 0)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.plain)
        .font(.caption.weight(.bold))
        .foregroundStyle(Palette.ink2)
        .frame(width: 26, height: 26)
        .padding(.top, Space.s3)
        .padding(.trailing, Space.s3)
        .frame(minWidth: HitTarget.min, minHeight: HitTarget.min, alignment: .topTrailing)
    }
}

/// Seven discs, Monday first, for the week `offset` weeks from this one.
/// Each column is a seventh of the width and the disc never outgrows it, so
/// seven always fit, today's ring included.
struct WeekDiscs: View {
    let data: HomeData
    let offset: Int
    var diameter: CGFloat = 16
    var letters = true
    /// The day of the month inside each disc, for medium and large.
    var numbers = false

    var body: some View {
        let now = Calendar.iso.date(byAdding: .weekOfYear, value: offset, to: data.now) ?? data.now
        let week = WeekDays(containing: now, trainedOn: data.liftedOn)
        let today = Calendar.iso.startOfDay(for: data.now)
        HStack(spacing: 0) {
            ForEach(Array(week.days.enumerated()), id: \.element.id) { index, day in
                VStack(spacing: 5) {
                    if letters { Text(day.letter).font(.topsetMicro).foregroundStyle(Palette.ink2) }
                    WeekDisc(
                        day: day, diameter: diameter, number: numbers,
                        planned: data.plannedWeekdays.contains(index + 1) && day.date >= today)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide).day()))
                .accessibilityValue(day.trained ? "Lifted" : "No workout")
            }
        }
    }
}

/// One day: filled with a check when lifted, a blue ring when still planned,
/// a faint ring otherwise. Today gets a ring of its own.
private struct WeekDisc: View {
    let day: WeekDays.Day
    let diameter: CGFloat
    let number: Bool
    let planned: Bool

    var body: some View {
        ZStack {
            Circle().fill(day.trained ? Palette.accent : Color.clear)
            if !day.trained {
                Circle().strokeBorder(
                    day.isToday || planned ? Palette.accentText : Palette.track, lineWidth: day.isToday ? 2.25 : 1.75)
            }
            if number {
                Text(verbatim: "\(day.number)")
                    .font((diameter > 30 ? Font.callout : Font.caption).weight(day.isToday ? .bold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(day.trained ? Palette.onAccent : (day.isToday ? Palette.ink : Palette.ink2))
            } else if day.trained {
                Image(systemName: "checkmark").font(.caption2.weight(.bold)).imageScale(.small)
                    .foregroundStyle(Palette.onAccent)
            }
        }
        .frame(width: diameter, height: diameter)
        .overlay {
            if day.isToday, day.trained { Circle().strokeBorder(Palette.accentText, lineWidth: 1.5).padding(-3) }
        }
    }
}

/// "Dec 7–13": the Monday-to-Sunday week holding a date. `HomeData` formats
/// these once per load; widget bodies read the stored strings.
nonisolated enum DayRange {
    /// "Dec 7–13", or "Nov 30–Dec 6" across a month. Built from calendar
    /// parts, not a formatter, because Home builds twelve of these off the
    /// main actor inside its load budget.
    static func week(containing date: Date) -> String {
        let interval = WeekDays(containing: date).interval
        var calendar = Calendar.iso
        calendar.locale = .current
        let months = calendar.shortMonthSymbols
        let start = calendar.dateComponents([.month, .day], from: interval.start)
        let end = calendar.dateComponents([.month, .day], from: interval.end.addingTimeInterval(-1))
        func month(_ parts: DateComponents) -> String { months[((parts.month ?? 1) - 1 + 12) % 12] }
        let first = "\(month(start)) \(start.day ?? 1)"
        let last = start.month == end.month ? "\(end.day ?? 1)" : "\(month(end)) \(end.day ?? 1)"
        return "\(first)–\(last)"
    }
}
