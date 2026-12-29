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
/// failure. Today's week draws it on its sky. The row is drawn only; the
/// screen says it to VoiceOver.
public struct WeekRow: View {
    private let days: [WeekRowDay]
    private let sky: TrailLight?
    @ScaledMetric(relativeTo: .body) private var diameter: CGFloat = 40

    /// - Parameter sky: the light it is drawn over, on the top of a page; nil on the page itself.
    public init(days: [WeekRowDay], on sky: TrailLight? = nil) {
        self.days = days
        self.sky = sky
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(days) { day in
                disc(day)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func disc(_ day: WeekRowDay) -> some View {
        if let sky {
            DayPlate(
                day.letter, day.lifted ? .trained : day.planned && !day.past ? .planned : .plain, isToday: day.isToday,
                light: sky, size: min(diameter, 46))
        } else {
            WeekRowDisc(day: day, filled: day.lifted)
        }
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
            .lineLimit(1).minimumScaleFactor(0.7)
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
