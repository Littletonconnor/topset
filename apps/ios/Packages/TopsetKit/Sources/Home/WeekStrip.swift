import DesignSystem
import SwiftUI

/// Monday to Sunday: trained days carry a volt dot, today a ring.
struct WeekStrip: View {
    let days: [WeekDays.Day]

    var body: some View {
        HStack(spacing: Space.s1) {
            ForEach(days) { day in
                VStack(spacing: Space.s1) {
                    Text(verbatim: day.letter)
                        .font(.topsetLabel)
                        .foregroundStyle(Palette.ink3)
                    Text(day.number.formatted())
                        .font(.topsetHeadline)
                        .monospacedDigit()
                        .foregroundStyle(day.isToday ? Palette.ink : Palette.ink2)
                    Circle()
                        .fill(day.trained ? Palette.accent : .clear)
                        .frame(width: 6, height: 6)
                }
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(day.trained ? Palette.surface2 : Palette.surface1, in: .rect(cornerRadius: Radius.sm))
                .overlay {
                    if day.isToday {
                        RoundedRectangle(cornerRadius: Radius.sm).strokeBorder(Palette.accentRing, lineWidth: 2)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).day()))
                .accessibilityValue(day.trained ? Text("Trained") : Text(verbatim: ""))
            }
        }
    }
}
