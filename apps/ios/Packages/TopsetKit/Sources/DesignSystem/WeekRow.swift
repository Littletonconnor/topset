import SwiftUI

/// One day of a week drawn as a disc: its letter and what happened on it.
public struct WeekRowDay: Identifiable, Equatable, Sendable {
    public let date: Date
    /// "M", "T", "W".
    public let letter: String
    public let isToday: Bool
    /// Before today.
    public let past: Bool
    public let lifted: Bool
    /// The program plans a workout on this day.
    public let planned: Bool
    public var id: Date { date }

    public init(date: Date, letter: String, isToday: Bool, past: Bool, lifted: Bool, planned: Bool) {
        self.date = date
        self.letter = letter
        self.isToday = isToday
        self.past = past
        self.lifted = lifted
        self.planned = planned
    }
}

/// A week, Monday first, as seven lettered discs spread across the row: filled
/// for a day lifted, a blue ring for today, a grey ring for a day the program
/// plans. A planned day that passed without a workout keeps its ring and dims,
/// with nothing red, so a missed day reads as what happened rather than a
/// failure. Home's week and Workout complete draw the same row. With
/// `landed` false, today's disc waits unfilled, so a screen can fill it as
/// its moment lands. The row is drawn only; the screen says it to VoiceOver.
public struct WeekRow: View {
    private let days: [WeekRowDay]
    private let landed: Bool

    public init(days: [WeekRowDay], landed: Bool = true) {
        self.days = days
        self.landed = landed
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(days) { day in
                WeekRowDisc(day: day, filled: day.lifted && (landed || !day.isToday))
                    .scaleEffect(day.isToday && !landed ? 0.6 : 1)
                    .motion(.enter, value: landed)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }
}

/// One day's disc with its letter. The disc never outgrows its seventh of the
/// row, so seven fit at every text size.
private struct WeekRowDisc: View {
    let day: WeekRowDay
    let filled: Bool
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
                if !filled, day.isToday {
                    Circle().strokeBorder(Palette.accentText, lineWidth: 2.5)
                } else if !filled, day.planned {
                    Circle().strokeBorder(Palette.track, lineWidth: 2)
                }
            }
            .overlay {
                if day.isToday, filled { Circle().strokeBorder(Palette.accentText, lineWidth: 2.5).padding(-5) }
            }
    }

    private var ahead: Bool { day.planned && !day.past }

    private var fill: Color {
        if filled { return Palette.accent }
        return ahead && !day.isToday ? Palette.surface1 : Color.clear
    }

    private var colour: Color {
        if filled { return Palette.onAccent }
        return day.isToday || ahead ? Palette.ink : Palette.ink2
    }
}

#Preview {
    let monday = Calendar(identifier: .iso8601).startOfDay(for: .now)
    let letters = ["M", "T", "W", "T", "F", "S", "S"]
    let days = letters.enumerated().map { index, letter in
        WeekRowDay(
            date: monday.addingTimeInterval(Double(index) * 86_400), letter: letter, isToday: index == 2,
            past: index < 2, lifted: index == 0 || index == 2, planned: [0, 2, 4, 5].contains(index))
    }
    WeekRow(days: days).padding().background(Palette.bg)
}
