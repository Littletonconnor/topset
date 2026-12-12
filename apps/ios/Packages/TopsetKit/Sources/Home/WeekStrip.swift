import DesignSystem
import SwiftUI

/// Monday to Sunday as seven discs: volt for a trained day, a ring for today,
/// faint for a day the program rests.
struct WeekStrip: View {
    let days: [WeekDays.Day]
    /// Weekdays the program trains, 1 for Monday; nil without a program.
    let planned: Set<Int>?

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                VStack(spacing: Space.s2) {
                    Text(verbatim: day.letter).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                    disc(day, resting: planned.map { !$0.contains(index + 1) } ?? false)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).day()))
                .accessibilityValue(day.trained ? Text("Trained") : Text(verbatim: ""))
            }
        }
        .padding(.vertical, Space.s4)
        .padding(.horizontal, Space.s2)
        .homeCard()
    }

    private func disc(_ day: WeekDays.Day, resting: Bool) -> some View {
        Text(day.number.formatted())
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .monospacedDigit()
            .foregroundStyle(day.trained ? Palette.onAccent : resting && !day.isToday ? Palette.ink3 : Palette.ink)
            .frame(width: 36, height: 36)
            .background {
                Circle().fill(day.trained ? Palette.accent : .clear)
            }
            .overlay {
                if day.isToday {
                    Circle().strokeBorder(Palette.accentText, lineWidth: 2.5)
                } else if !day.trained, !resting {
                    Circle().strokeBorder(Palette.fillControlStrong, lineWidth: 2)
                }
            }
    }
}
