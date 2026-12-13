import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Today's card, first on Home. Topset owns it: the lifter never moves or
/// removes it, and its one blue button (Start, then Resume in the same spot
/// and style) is the first thing on the page. It scrolls with the widgets, so
/// it never covers them.
struct TodayCard: View {
    let today: HomeToday
    let running: Workout?
    let week: (now: Int, of: Int)?
    let hasAI: Bool
    let onRoute: (HomeRoute) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                eyebrow.font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2).lineLimit(1)
                Spacer(minLength: 0)
                if showsProgramLink {
                    Button {
                        onRoute(.programs)
                    } label: {
                        HStack(spacing: 3) {
                            Text("See program")
                            Image(glyph: "chevron.right").font(.caption.weight(.bold))
                        }
                    }
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(Palette.accentText)
                    .buttonStyle(.plain)
                    .frame(minHeight: HitTarget.min)
                    .padding(.vertical, -Space.s3)
                }
            }
            Text(title).font(.topsetTitle1).foregroundStyle(Palette.ink).lineLimit(1).minimumScaleFactor(0.8)
                .padding(.top, Space.s1)
            if let detail {
                Text(detail).font(isSentence ? .topsetBody : .topsetCallout).foregroundStyle(Palette.ink2)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.s1)
            }
            buttons.padding(.top, Space.s4)
        }
        .padding(Space.s5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.widgetSurface, in: .rect(cornerRadius: Radius.xl + 4, style: .continuous))
    }

    /// Get started and Block done explain themselves in a sentence; the rest give figures.
    private var isSentence: Bool {
        guard running == nil else { return false }
        switch today {
        case .noProgram, .ended: return true
        default: return false
        }
    }

    /// See program sits on the eyebrow line when the day has no planned workout to start.
    private var showsProgramLink: Bool {
        guard running == nil else { return false }
        switch today {
        case .rest, .done, .startsLater: return true
        default: return false
        }
    }

    @ViewBuilder
    private var eyebrow: some View {
        if let running {
            TimelineView(.periodic(from: running.startedAt, by: 1)) { context in
                Label {
                    Text(
                        "In progress · \(Duration.seconds(context.date.timeIntervalSince(running.startedAt)).formatted(.time(pattern: .minuteSecond)))"
                    )
                } icon: {
                    Circle().fill(Palette.statusUp).frame(width: 8, height: 8)
                }
                .foregroundStyle(Palette.statusUp)
            }
        } else {
            Text(eyebrowText)
        }
    }

    private var eyebrowText: String {
        let ofWeeks = week.map { " · week \($0.now) of \($0.of)" } ?? ""
        switch today {
        case .noProgram: return String(localized: "Get started")
        case .ended: return String(localized: "Block done")
        case .startsLater(_, let date): return "Program starts \(date.formatted(.dateTime.weekday(.wide)))"
        case .today: return "Today\(ofWeeks)"
        case .done: return "Done today\(ofWeeks)"
        case .rest: return "Rest day\(ofWeeks)"
        }
    }

    private var title: String {
        if let running { return running.name }
        switch today {
        case .noProgram: return String(localized: "What will you train?")
        case .ended(let name): return "\(name) is done"
        case .startsLater(let day, _), .today(let day, _): return day.name
        case .done(let name, _): return name
        case .rest(let next):
            return next.map { "Next: \($0.day.name), \($0.date.formatted(.dateTime.weekday(.wide)))" } ?? "Rest"
        }
    }

    private var detail: String? {
        if let running {
            let sets = running.exercises.flatMap(\.sets)
            let count = "\(sets.count(where: \.isLogged)) of \(sets.count) sets"
            return Self.nextSet(in: running).map { "\(count)\n\($0)" } ?? count
        }
        switch today {
        case .noProgram:
            return String(
                localized:
                    "Build a program, or just start lifting. Topset suggests next time’s weights from what you log.")
        case .ended:
            return String(
                localized: "Run it again from Monday: same days, and the weights pick up from what you logged.")
        case .startsLater(let day, _), .today(let day, _): return PlanText.summary(day)
        case .done(_, let next):
            return next.map { "Next: \($0.day.name), \($0.date.formatted(.dateTime.weekday(.wide)))" }
        case .rest(let next): return next.map { PlanText.summary($0.day) }
        }
    }

    private var buttons: some View {
        VStack(spacing: Space.s1) { actions }
    }

    @ViewBuilder
    private var actions: some View {
        if let running {
            PrimaryButton("Resume \(running.name)", systemImage: "play.fill", detail: nil) { onRoute(.resumeWorkout) }
        } else {
            switch today {
            case .today(let day, _):
                PrimaryButton("Start \(day.name)", systemImage: "play.fill", detail: nil) { onRoute(.startDay(day)) }
            case .noProgram:
                PrimaryButton("Build a program", systemImage: "list.bullet") { onRoute(.programs) }
                textButtons {
                    Button("Empty workout", glyph: "plus") { onRoute(.startWorkout) }
                    Button("Ask your AI", glyph: "sparkles") { onRoute(hasAI ? .programs : .connectAI) }
                }
            case .ended:
                PrimaryButton("Start again on Monday", systemImage: "play.fill", detail: nil) { onRoute(.startAgain) }
                textButtons {
                    Button("Edit it first") { onRoute(.newProgram(.copy)) }
                    Button("Write a new one") { onRoute(.newProgram(.build)) }
                    if hasAI { Button("Ask your AI", glyph: "sparkles") { onRoute(.newProgram(.ask)) } }
                }
            case .startsLater(let day, _):
                TintedButton(title: "Start \(day.name) now") { onRoute(.startDay(day)) }
            case .rest, .done:
                TintedButton(title: String(localized: "Train anyway")) { onRoute(.startWorkout) }
            }
        }
    }
}

extension TodayCard {
    /// "Next: Front squat · set 2 · 185 × 5 @ 7": the first set not yet
    /// logged, in the workout's order. Nil once every set is logged.
    static func nextSet(in workout: Workout) -> String? {
        for lift in workout.orderedExercises {
            let sets = lift.orderedSets
            guard let set = sets.first(where: { !$0.isLogged }) else { continue }
            let working = sets.filter { $0.type != .warmup }
            let label =
                set.type == .warmup
                ? String(localized: "warm-up")
                : String(localized: "set \((working.firstIndex { $0.id == set.id } ?? 0) + 1)")
            var figure = set.reps.map { reps in set.loadLb.map { "\(poundsText($0)) × \(reps)" } ?? "\(reps) reps" }
            if let rpe = set.rpe, let shown = figure { figure = "\(shown) @ \(decimalText(rpe))" }
            return (["Next: \(lift.name)", label] + [figure].compactMap { $0 }).joined(separator: " · ")
        }
        return nil
    }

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

/// The one action on a card whose day has no planned workout: full width
/// like Start, tinted blue instead of solid, so solid blue stays the day's
/// planned workout.
private struct TintedButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, glyph: "play.fill")
                .font(.topsetHeadline)
                .foregroundStyle(Palette.accentText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: HitTarget.primary)
                .background(Palette.accentText.opacity(0.14), in: .rect(cornerRadius: Radius.xl))
                .contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
    }
}
