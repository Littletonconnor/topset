import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Today's card, first on Home. Topset owns it: the lifter never moves or
/// removes it, and its one blue button is the first thing on the page. It
/// scrolls with the widgets, so it never covers them. Home leaves it out while
/// a workout runs: the workout bar above the tabs resumes it.
struct TodayCard: View {
    let today: HomeToday
    let week: (now: Int, of: Int)?
    let hasAI: Bool
    let onRoute: (HomeRoute) -> Void
    /// At the accessibility text sizes See program moves under the eyebrow and lines may wrap.
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card(.hero) { content }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            let large = typeSize.isAccessibilitySize
            let top =
                large
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.s2))
            top {
                eyebrow.font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2).lineLimit(large ? 3 : 1)
                if !large { Spacer(minLength: 0) }
                if showsProgramLink {
                    Button {
                        onRoute(.programs)
                    } label: {
                        HStack(spacing: 3) {
                            Text("See program")
                            Image(glyph: "chevron.right").font(.caption.weight(.bold))
                        }
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                    }
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(Palette.accentText)
                    .buttonStyle(.plain)
                    .padding(.vertical, large ? 0 : -Space.s3)
                }
            }
            Text(title).font(.topsetTitle1).foregroundStyle(Palette.ink).lineLimit(large ? 4 : 1).minimumScaleFactor(
                0.8
            )
            .padding(.top, Space.s1)
            if let detail {
                Text(detail).font(isSentence ? .topsetBody : .topsetCallout).foregroundStyle(Palette.ink2)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.s1)
            }
            buttons.padding(.top, Space.s4)
        }
    }

    /// Get started and Block done explain themselves in a sentence; the rest give figures.
    private var isSentence: Bool {
        switch today {
        case .noProgram, .ended: return true
        default: return false
        }
    }

    /// See program sits on the eyebrow line when the day has no planned workout to start.
    private var showsProgramLink: Bool {
        switch today {
        case .rest, .done, .startsLater, .weekDone: return true
        default: return false
        }
    }

    private var eyebrow: Text { Text(eyebrowText) }

    private var eyebrowText: String {
        let ofWeeks = week.map { " · week \($0.now) of \($0.of)" } ?? ""
        switch today {
        case .noProgram: return String(localized: "Get started")
        case .ended: return String(localized: "Block done")
        case .startsLater(_, let date): return "Program starts \(date.formatted(.dateTime.weekday(.wide)))"
        case .today: return "Today\(ofWeeks)"
        case .done(_, let on, _):
            let when = Calendar.current.isDateInToday(on) ? "today" : on.formatted(.dateTime.weekday(.wide))
            return "Done \(when)\(ofWeeks)"
        case .rest: return "Rest day\(ofWeeks)"
        case .upNext: return "Up next\(ofWeeks)"
        case .weekDone(let count, _):
            return week.map { "Week \($0.now) done · \(count) of \(count)" } ?? "Week done · \(count) of \(count)"
        }
    }

    private var title: String {
        switch today {
        case .noProgram: return String(localized: "What will you train?")
        case .ended(let name): return "\(name) is done"
        case .startsLater(let day, _), .today(let day, _): return day.name
        case .done(let name, _, _): return name
        case .rest(let next), .weekDone(_, let next):
            return next.map { "Next: \($0.day.name), \($0.date.formatted(.dateTime.weekday(.wide)))" } ?? "Rest"
        case .upNext(let day, _, _): return day.name
        }
    }

    private var detail: String? {
        switch today {
        case .noProgram:
            return String(
                localized:
                    "Build a program, or just start lifting. Topset suggests next time’s weights from what you log.")
        case .ended:
            return String(
                localized: "Run it again from Monday: same days, and the weights pick up from what you logged.")
        case .startsLater(let day, _), .today(let day, _): return PlanText.summary(day)
        case .done(_, _, let next):
            return next.map { "Next: \($0.day.name), \($0.date.formatted(.dateTime.weekday(.wide)))" }
        case .rest(let next), .weekDone(_, let next): return next.map { PlanText.summary($0.day) }
        case .upNext(let day, let place, let of): return "Day \(place) of \(of) · \(PlanText.summary(day))"
        }
    }

    private var buttons: some View {
        VStack(spacing: Space.s1) { actions }
    }

    @ViewBuilder
    private var actions: some View {
        switch today {
        case .today(let day, _), .upNext(let day, _, _):
            CardButton(verbatim: "Start \(day.name)", glyph: "play.fill") { onRoute(.startDay(day)) }
        case .weekDone(_, let next):
            CardButton("Train anyway", .tinted, glyph: "play.fill") {
                onRoute(next.map { .startDay($0.day) } ?? .startWorkout)
            }
        case .noProgram:
            CardButton("Build a program", glyph: "list.bullet") { onRoute(.programs) }
            textButtons {
                Button("Empty workout", glyph: "plus") { onRoute(.startWorkout) }
                Button("Ask your AI", glyph: "sparkles") { onRoute(hasAI ? .programs : .connectAI) }
            }
        case .ended:
            CardButton("Start again on Monday", glyph: "play.fill") { onRoute(.startAgain) }
            textButtons {
                Button("Build one for me") { onRoute(.newProgram(.forMe)) }
                Button("Edit it first") { onRoute(.newProgram(.copy)) }
                Button("Write a new one") { onRoute(.newProgram(.build)) }
                if hasAI { Button("Ask your AI", glyph: "sparkles") { onRoute(.newProgram(.ask)) } }
            }
        case .startsLater(let day, _):
            CardButton(verbatim: "Start \(day.name) now", .tinted, glyph: "play.fill") { onRoute(.startDay(day)) }
        case .rest, .done:
            CardButton("Train anyway", .tinted, glyph: "play.fill") { onRoute(.startWorkout) }
        }
    }
}

extension TodayCard {
    /// The quieter choices under the card's one blue button, side by side.
    fileprivate func textButtons(@ViewBuilder _ buttons: () -> some View) -> some View {
        HStack(spacing: Space.s5) { buttons() }
            .font(.topsetCallout.weight(.semibold))
            .foregroundStyle(Palette.accentText)
            .buttonStyle(.plain)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            .padding(.top, Space.s1)
    }
}
