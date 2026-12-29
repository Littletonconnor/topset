import Contracts
import DesignSystem
import Store
import SwiftUI

/// The buttons of Today's workout for each kind of day: its one blue Start,
/// and the quieter choices under it. On the ground at the top of Today, or
/// held above the tab bar at the accessibility text sizes. It says when its
/// Start is below the page, so Home can hold one.
struct TodayActions: View {
    let today: HomeToday
    let hasAI: Bool
    /// The time picked for today's workout, or nil for all of it.
    var minutes: Int?
    /// Two sets of each lift or all of them, under Start after time away.
    var easy: EasySets?
    /// The quieter choices are white on the picture's ground.
    var isOnGround = false
    let onRoute: (HomeRoute) -> Void
    /// Where the page's room ends, and what hears that the main button is below it.
    var foot = CGFloat.infinity
    var onBelow: (Bool) -> Void = { _ in }

    var body: some View {
        let main = Self.main(today, minutes: minutes, easy: easy)
        let links = Self.links(today, hasAI: hasAI)
        VStack(spacing: Space.s1) {
            CardButton(verbatim: main.title, systemImage: main.systemImage) {
                onRoute(main.route)
            }
            .short(Self.short(today))
            .onGeometryChange(for: Bool.self) { [foot] in
                Self.isBelow($0.frame(in: .global).maxY, foot: foot)
            } action: {
                onBelow($0)
            }
            if let easy { allSets(easy) }
            if !links.isEmpty {
                HStack(spacing: Space.s5) {
                    ForEach(links, id: \.title) { link in
                        Button(link.title, systemImage: link.systemImage) { onRoute(link.route) }
                    }
                }
                .font(.topsetCallout.weight(.semibold))
                .foregroundStyle(quiet)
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

    private var quiet: Color { isOnGround ? .white : Palette.accentText }

    /// Whether some of a button that ends here is under the page's foot.
    nonisolated static func isBelow(_ end: CGFloat, foot: CGFloat) -> Bool { end > foot + 1 }

    private func allSets(_ easy: EasySets) -> some View {
        Button(action: easy.toggle) {
            Group {
                if easy.allSets { Text("Do two sets of each lift") } else { Text("Do all the sets") }
            }
            .font(.topsetCallout.weight(.semibold))
            .foregroundStyle(quiet)
            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.top, Space.s1)
    }
}

/// What the card offers: one main action, then the quieter ones. Each name
/// says exactly what opens, so a rest day's button starts the workout it names.
extension TodayActions {
    struct Choice: Equatable {
        let title: String
        var systemImage = "play.fill"
        let route: HomeRoute
    }

    /// - Parameters:
    ///   - minutes: the time picked for today's workout, or nil for all of it.
    ///   - easy: whether a workout after time away has every set.
    static func main(_ today: HomeToday, minutes: Int? = nil, easy: EasySets? = nil) -> Choice {
        switch today {
        case .today(let day, _), .upNext(let day, _, _), .back(_, let day):
            return Choice(
                title: String(localized: "Start \(day.name)"),
                route: .startDay(day, size: .init(minutes: minutes, sets: easy?.allSets == true ? .all : .planned)))
        case .noProgram:
            return Choice(
                title: String(localized: "Find my program"), systemImage: "wand.and.stars", route: .newProgram(.forMe))
        case .again(let next):
            return Choice(
                title: next.isNamed ? String(localized: "Do \(next.day.name) again") : String(localized: "Do it again"),
                route: .doAgain(
                    workoutID: next.workoutID,
                    size: .init(minutes: minutes, sets: easy?.allSets == false ? .two : .planned)))
        case .ended: return Choice(title: String(localized: "Start again on Monday"), route: .startAgain)
        case .startsLater(let day, _): return now(day)
        case .off(let day, let change, let next):
            if case .moved = change.kind { return now(day) }
            return next.map { now($0.day) } ?? empty
        case .rest(let next), .done(_, _, let next), .weekDone(_, let next):
            return next.map { now($0.day) } ?? empty
        }
    }

    /// "Start" on a day whose workout Today already names over the button; nil keeps every word.
    static func short(_ today: HomeToday) -> LocalizedStringKey? {
        switch today {
        case .today, .upNext, .back: "Start"
        case .noProgram, .again, .ended, .startsLater, .off, .rest, .done, .weekDone: nil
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
        case .ended:
            return [
                Choice(title: String(localized: "Pick a new program"), systemImage: "list.bullet", route: .programs)
            ]
        case .rest(let next): return next == nil ? [run] : [empty, run]
        case .off(_, let change, let next):
            if case .moved = change.kind { return [] }
            return next == nil ? [run] : [empty, run]
        case .today, .upNext, .startsLater, .done, .weekDone, .back: return []
        }
    }

    /// The next workout, started early.
    private static func now(_ day: ProgramDay) -> Choice {
        Choice(title: String(localized: "Start \(day.name) now"), route: .startDay(day))
    }

    private static var empty: Choice {
        Choice(
            title: String(localized: "Empty workout"), systemImage: "plus", route: .startWorkout)
    }

    private static var run: Choice {
        Choice(
            title: String(localized: "Cardio"), systemImage: "figure.mixed.cardio", route: .trackRun)
    }

    private static var askAI: Choice {
        Choice(title: String(localized: "Ask your AI"), systemImage: "sparkles", route: .newProgram(.ask))
    }
}
