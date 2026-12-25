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
    /// Short on time, under Start on a day with a workout to do.
    var time: ShortTime?
    /// Two sets of each lift or all of them, under Start after time away.
    var easy: EasySets?
    let onRoute: (HomeRoute) -> Void

    var body: some View {
        let main = Self.main(today, minutes: time?.minutes, easy: easy)
        let links = Self.links(today, hasAI: hasAI)
        VStack(spacing: Space.s1) {
            CardButton(verbatim: main.title, main.isPlanned ? .filled : .tinted, systemImage: main.systemImage) {
                onRoute(main.route)
            }
            if let time { timeMenu(time) }
            if let easy { allSets(easy) }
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

    private func allSets(_ easy: EasySets) -> some View {
        Button(action: easy.toggle) {
            Group {
                if easy.allSets { Text("Do two sets of each lift") } else { Text("Do all the sets") }
            }
            .font(.topsetCallout.weight(.semibold))
            .foregroundStyle(Palette.accentText)
            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.top, Space.s1)
    }

    /// A native menu of times; the card shows what stays as soon as one is picked.
    private func timeMenu(_ time: ShortTime) -> some View {
        Menu {
            Picker(
                "How long do you have?",
                selection: Binding(get: { time.minutes }, set: { minutes in time.pick(minutes) })
            ) {
                Text("Full workout").tag(Int?.none)
                ForEach(time.choices, id: \.self) { Text("\($0) min").tag(Int?.some($0)) }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: Space.s2) {
                Image(systemName: "clock")
                if let minutes = time.minutes {
                    Text("\(minutes) min")
                    Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.semibold))
                } else {
                    Text("Short on time")
                }
            }
            .font(.topsetCallout.weight(.semibold))
            .foregroundStyle(Palette.accentText)
            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .padding(.top, Space.s1)
        .accessibilityLabel(Text("Short on time"))
        .accessibilityValue(Text(verbatim: time.minutes.map { "\($0) min" } ?? String(localized: "Full workout")))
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
                isPlanned: !Calendar.current.isDateInToday(next.last),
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
