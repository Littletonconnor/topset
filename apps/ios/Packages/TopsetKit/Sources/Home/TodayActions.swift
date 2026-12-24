import Contracts
import DesignSystem
import Store
import SwiftUI

/// The buttons of Today's card for each kind of day: its one blue Start, or a
/// tinted one when nothing is planned, and the quieter choices under it. In
/// the card, or held above the tab bar at the accessibility text sizes.
struct TodayActions: View {
    let today: HomeToday
    let hasAI: Bool
    let onRoute: (HomeRoute) -> Void

    var body: some View {
        let main = Self.main(today)
        let links = Self.links(today, hasAI: hasAI)
        VStack(spacing: Space.s1) {
            CardButton(verbatim: main.title, main.isPlanned ? .filled : .tinted, systemImage: main.systemImage) {
                onRoute(main.route)
            }
            if !links.isEmpty {
                HStack(spacing: Space.s5) {
                    ForEach(links, id: \.title) { link in
                        Button(link.title, systemImage: link.systemImage) { onRoute(link.route) }
                    }
                }
                .font(.topsetCallout.weight(.semibold))
                .foregroundStyle(Palette.accentText)
                .buttonStyle(.plain)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                // Two names side by side: any larger and each is cut to a few letters.
                .inFixedShape()
                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                .padding(.top, Space.s1)
            }
        }
    }
}

/// What the card offers: one main action, then the quieter ones. Each name
/// says exactly what opens, so a rest day's button starts the workout it names.
extension TodayActions {
    struct Choice: Equatable {
        let title: String
        var systemImage = "play.fill"
        /// Solid blue for the day's own workout; tinted when nothing is planned.
        var isPlanned = true
        let route: HomeRoute
    }

    static func main(_ today: HomeToday) -> Choice {
        switch today {
        case .today(let day, _), .upNext(let day, _, _):
            return Choice(title: String(localized: "Start \(day.name)"), route: .startDay(day))
        case .noProgram:
            return Choice(
                title: String(localized: "Find my program"), systemImage: "wand.and.stars", route: .newProgram(.forMe))
        case .again(let next):
            return Choice(
                title: next.isNamed ? String(localized: "Do \(next.day.name) again") : String(localized: "Do it again"),
                isPlanned: !Calendar.current.isDateInToday(next.last), route: .doAgain(workoutID: next.workoutID))
        case .back(let layoff, _):
            return Choice(title: String(localized: "Pick up at week \(layoff.week)"), route: .pickUp)
        case .ended: return Choice(title: String(localized: "Start again on Monday"), route: .startAgain)
        case .startsLater(let day, _): return now(day)
        case .off(let day, let change, let next):
            if case .moved = change.kind { return now(day) }
            return next.map { now($0.day) } ?? empty
        case .rest(let next), .done(_, _, let next), .weekDone(_, let next):
            return next.map { now($0.day) } ?? empty
        }
    }

    static func links(_ today: HomeToday, hasAI: Bool) -> [Choice] {
        switch today {
        case .noProgram:
            return [empty] + (hasAI ? [askAI] : [])
        case .again:
            return [
                Choice(
                    title: String(localized: "Find my program"), systemImage: "wand.and.stars",
                    route: .newProgram(.forMe)), empty,
            ]
        case .back:
            return [
                Choice(
                    title: String(localized: "Start from week 1"), systemImage: "arrow.counterclockwise",
                    route: .startFresh)
            ]
        case .ended:
            return [
                Choice(title: String(localized: "Pick a new program"), systemImage: "list.bullet", route: .programs)
            ]
        case .rest(let next): return next == nil ? [run] : [empty, run]
        case .off(_, let change, let next):
            if case .moved = change.kind { return [] }
            return next == nil ? [run] : [empty, run]
        case .today, .upNext, .startsLater, .done, .weekDone: return []
        }
    }

    /// The next workout, started early.
    private static func now(_ day: ProgramDay) -> Choice {
        Choice(title: String(localized: "Start \(day.name) now"), isPlanned: false, route: .startDay(day))
    }

    private static var empty: Choice {
        Choice(
            title: String(localized: "Empty workout"), systemImage: "plus", isPlanned: false, route: .startWorkout)
    }

    private static var run: Choice {
        Choice(
            title: String(localized: "Cardio"), systemImage: "figure.mixed.cardio", isPlanned: false, route: .trackRun)
    }

    private static var askAI: Choice {
        Choice(title: String(localized: "Ask your AI"), systemImage: "sparkles", route: .newProgram(.ask))
    }
}
