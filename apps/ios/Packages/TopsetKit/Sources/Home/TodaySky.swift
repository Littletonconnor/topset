import Contracts
import DesignSystem
import Store
import SwiftUI

/// The top of Today: the day, the week as plates, and the workout to do with its lifts on the ground and Start under
/// them, on a sky from the top of the screen.
struct TodaySky: View {
    let card: TodayCard
    /// Nil until Today is read.
    let week: WeekPlan?
    let now: Date
    let place: SkyPlace
    let light: TrailLight
    /// Another card, such as a max day's, or the running workout's bar has the day: the sky keeps to the week.
    let isQuiet: Bool
    let onCalendar: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        SkyHeader(isQuiet ? .land : card.picture, place: place, light: light, startsBesideBar: true) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Today").font(.topsetLargeTitle).accessibilityAddTraits(.isHeader)
                    Text(now, format: .dateTime.weekday(.wide).month(.wide).day()).font(.topsetFootnote)
                }
                // Clear of the ⋯ beside it, on a day with one.
                .padding(.trailing, HitTarget.min + Space.s4)
                if let week {
                    WeekStrip(week: week, light: light, onOpen: onCalendar)
                        .padding(.horizontal, -Space.s2)
                        .padding(.top, Space.s3)
                }
                if !isQuiet {
                    SkyWords(eyebrow: card.eyebrowText, title: card.title, detail: card.lines)
                        .padding(.top, Space.s3)
                }
            }
        } ground: {
            // At the largest text Home holds Start above the tab bar instead.
            if !isQuiet, !TodayCard.pinsStart(card.today, at: typeSize) {
                card.actions.padding(.horizontal, Space.s4)
            }
        }
    }
}

extension TodayCard {
    /// The workout to come side by side on the ground, or the lift that starts it where there is only that to show.
    var picture: HeaderPicture {
        let day = lineup ?? next
        let lifts = day?.prescriptions.map { WorkoutFloor.Lift($0.exerciseID, sets: $0.sets) } ?? []
        return lifts.count > 1 ? .lifts(lifts) : .lifter(day?.prescriptions.first?.exerciseID ?? "overhead-press")
    }

    /// The day after a rest or a day off.
    private var next: ProgramDay? {
        switch today {
        case .rest(let next), .off(_, _, let next): next?.day
        default: nil
        }
    }

    /// What this week changed about the day, and what else to know, under its name.
    var lines: String? {
        let lines = [shownNote, detail].compactMap(\.self)
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    var actions: some View {
        TodayActions(
            today: today, hasAI: hasAI, minutes: short?.minutes, easy: easy, isOnGround: true, onRoute: onRoute,
            foot: foot, onBelow: onStartBelow)
    }
}
