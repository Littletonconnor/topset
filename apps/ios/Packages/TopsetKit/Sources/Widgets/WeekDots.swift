import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// The week as seven dots: a volt check for a day trained, a ring for a day
/// the program plans, a faint dot for a day off. Today's dot is ringed in ink.
struct WeekDots: View {
    let week: WidgetSnapshot.Week
    let now: Date
    var size: CGFloat = 14

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { index in
                dot(index).frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "\(week.trained.filter(\.self).count) days trained this week"))
    }

    @ViewBuilder private func dot(_ index: Int) -> some View {
        let trained = week.trained.indices.contains(index) && week.trained[index]
        let planned = week.planned.indices.contains(index) && week.planned[index]
        let isToday = index == Self.todayIndex(week, now: now)
        ZStack {
            if trained {
                Circle().fill(Palette.accent)
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.5, weight: .heavy))
                    .foregroundStyle(Palette.onAccent)
            } else if planned {
                Circle().strokeBorder(isToday ? Palette.ink : Palette.ink3, lineWidth: isToday ? 2 : 1.5)
            } else {
                Circle().fill(Palette.fillControlStrong).padding(size * 0.3)
            }
        }
        .frame(width: size, height: size)
        .widgetAccentable(trained)
    }

    /// Which of the seven days is today, or nil when the week is not this one.
    static func todayIndex(_ week: WidgetSnapshot.Week, now: Date, calendar: Calendar = .current) -> Int? {
        guard let start = week.start else { return nil }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: now).day ?? -1
        return (0..<7).contains(days) ? days : nil
    }
}
