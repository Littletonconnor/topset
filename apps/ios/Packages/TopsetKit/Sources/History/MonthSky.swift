import DesignSystem
import SwiftUI

/// The top of a month's page: its name, how many days and one fact, then the days themselves on a sky, with a lifter
/// in the corner no month ever fills.
struct MonthSky: View {
    let calendar: MonthCalendar
    let summary: MonthSummary
    /// The lift of the month's latest workout.
    let lift: String
    let place: SkyPlace
    /// The day tapped, named on the ground in place of what the colours mean.
    var chosen: ChosenDay?
    var onClose: () -> Void = {}

    private static let lifter: CGFloat = 84

    var body: some View {
        let light = calendar.light
        SkyStage(place: place, light: light, height: MonthCalendar.height) {
            words.padding(.bottom, Space.s2)
        } chart: {
            calendar
        } ground: {
            // The keys keep their room under the day's name, so the list doesn't move as a day is tapped.
            ZStack(alignment: .leading) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    if !calendar.bests.isEmpty { gold }
                    if toCome > 0 { white }
                }
                .opacity(chosen == nil ? 1 : 0)
                .accessibilityHidden(chosen != nil)
                if let chosen {
                    ChosenDayTag(day: chosen, onClose: onClose)
                        // Clear of the lifter, whose feet are on this ground.
                        .padding(.leading, Space.s5)
                        .padding(.trailing, 140)
                }
            }
            .frame(minHeight: ChosenDayTag.height)
        } sky: { chart in
            let across = chart.maxX - 82
            // By day the plate is large and low behind the last weeks; darker skies keep it small, clear of the dates.
            let radius: CGFloat = light == .day ? 84 : 46
            LiftSky(
                lift, light: light, floor: chart.maxY,
                plate: CGPoint(x: across + place.margin, y: chart.maxY - (light == .day ? 50 : 42)),
                lifter: across + place.margin, figure: Self.lifter, radius: radius)
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            title
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                if let count = summary.count {
                    Text(verbatim: count).numberStyle(.xl)
                    Text(verbatim: summary.unit).font(.topsetTitle2)
                } else {
                    Text(verbatim: summary.unit).font(.topsetTitle1)
                }
            }
            if let detail = summary.detail { Text(verbatim: detail).font(.topsetBody) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// "December 2026": the month bold, the year quieter.
    private var title: some View {
        let month = Text(calendar.grid.interval.start, format: .dateTime.month(.wide)).fontWeight(.semibold)
        let year = Text(calendar.grid.interval.start, format: .dateTime.year())
        return Text("\(month) \(year)").font(.topsetTitle3)
    }

    /// What a gold day is, the first time and every time.
    private var gold: some View {
        key(.best, calendar.bests.count == 1 ? "New best on 1 day" : "New best on \(calendar.bests.count) days")
    }

    /// What a white day is. A month still ahead says so in its big line.
    private var white: some View {
        key(.planned, toCome == 1 ? "1 day planned" : "\(toCome) days planned")
    }

    /// The days still to train in a month that has started.
    private var toCome: Int {
        guard calendar.grid.interval.start <= .now else { return 0 }
        return calendar.planned.count { calendar.trained[$0] == nil }
    }

    private func key(_ mark: DayPlate.Mark, _ words: LocalizedStringKey) -> some View {
        HStack(spacing: Space.s2) {
            DayPlate("", mark, isToday: false, light: calendar.light, size: 20).accessibilityHidden(true)
            Text(words).font(.topsetBody).foregroundStyle(.white)
        }
        // Clear of the lifter, whose feet are on this ground.
        .padding(.leading, Space.s5)
        .padding(.trailing, 140)
    }
}
