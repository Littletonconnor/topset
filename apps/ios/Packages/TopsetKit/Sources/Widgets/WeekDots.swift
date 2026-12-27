import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// The week as seven dots under their weekday letters: a blue check for a day trained, a ring for a day
/// the program plans, a faint dot for a day off. Today's letter is bold ink and
/// its planned dot is ringed in ink.
struct WeekDots: View {
    let week: WidgetSnapshot.Week
    let now: Date
    var size: CGFloat = 16
    /// Today's letter and rings, and the other days', for what is behind them.
    var ink = Palette.ink
    var quiet = Palette.ink2

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { index in
                let isToday = index == Self.todayIndex(week, now: now)
                VStack(spacing: Space.s1) {
                    if let letter = Self.letter(index, of: week) {
                        Text(verbatim: letter)
                            .font(.topsetMicro)
                            // Over a picture both colours are the same, so the weight says which is today.
                            .fontWeight(isToday ? .bold : .regular)
                            .foregroundStyle(isToday ? ink : quiet)
                    }
                    dot(index)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: Self.spoken(week.trained.filter(\.self).count)))
    }

    private static func spoken(_ days: Int) -> String {
        days == 1 ? "1 day trained this week" : "\(days) days trained this week"
    }

    @ViewBuilder private func dot(_ index: Int) -> some View {
        let trained = week.trained.indices.contains(index) && week.trained[index]
        let planned = week.planned.indices.contains(index) && week.planned[index]
        let isToday = index == Self.todayIndex(week, now: now)
        ZStack {
            if trained {
                Circle().fill(Palette.accent)
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.5, weight: .bold))
                    .foregroundStyle(Palette.onAccent)
            } else if planned {
                Circle().strokeBorder(isToday ? ink : quiet.opacity(0.7), lineWidth: isToday ? 2 : 1.5)
            } else {
                Circle().fill(quiet.opacity(0.35)).padding(size * 0.3)
            }
        }
        .frame(width: size, height: size)
        .widgetAccentable(trained)
    }

    /// "M", "T": a day's letter in the lifter's language, or nil before the app has written a week.
    static func letter(_ index: Int, of week: WidgetSnapshot.Week, calendar: Calendar = .current) -> String? {
        guard let start = week.start, let day = calendar.date(byAdding: .day, value: index, to: start) else {
            return nil
        }
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let weekday = calendar.component(.weekday, from: day) - 1
        return symbols.indices.contains(weekday) ? symbols[weekday] : nil
    }

    /// Which of the seven days is today, or nil when the week is not this one.
    static func todayIndex(_ week: WidgetSnapshot.Week, now: Date, calendar: Calendar = .current) -> Int? {
        guard let start = week.start else { return nil }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: now).day ?? -1
        return (0..<7).contains(days) ? days : nil
    }
}
