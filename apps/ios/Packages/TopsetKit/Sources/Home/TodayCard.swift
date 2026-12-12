import Contracts
import DesignSystem
import Store
import SwiftUI

/// Today's card, pinned above the tab bar where the thumb already is. Topset
/// owns it: it is never moved, covered or removed, and its one blue button
/// (Start, then Resume in the same spot and style) is always in reach.
struct TodayCard: View {
    let today: HomeToday
    let running: Workout?
    let week: (now: Int, of: Int)?
    let hasAI: Bool
    let onRoute: (HomeRoute) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            eyebrow.font(.topsetLabel).foregroundStyle(Palette.ink2).lineLimit(1)
            Text(title).font(.topsetTitle2).foregroundStyle(Palette.ink).lineLimit(1)
            if let detail { Text(detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2) }
            buttons.padding(.top, Space.s2)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: .rect(cornerRadius: Radius.xl, style: .continuous))
        .padding(.horizontal, Space.s3)
        .padding(.bottom, Space.s2)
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
        case .startsLater(_, let date): return "Starts \(date.formatted(.dateTime.weekday(.wide)))"
        case .today: return "Today\(ofWeeks)"
        case .done: return String(localized: "Done today")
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
            return "\(sets.count(where: \.isLogged)) of \(sets.count) sets"
        }
        switch today {
        case .noProgram:
            return String(
                localized:
                    "Build a program, or just start lifting. Topset suggests next time’s weights from what you log.")
        case .ended: return String(localized: "Start the next block from what you logged, or write a new one.")
        case .startsLater(let day, _), .today(let day, _): return PlanText.summary(day)
        case .done(_, let next):
            return next.map { "Next: \($0.day.name), \($0.date.formatted(.dateTime.weekday(.wide)))" }
        case .rest(let next): return next.map { PlanText.summary($0.day) }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if let running {
            PrimaryButton("Resume \(running.name)", systemImage: "play.fill", detail: nil) { onRoute(.resumeWorkout) }
        } else {
            switch today {
            case .today(let day, _):
                PrimaryButton("Start \(day.name)", systemImage: "play.fill", detail: nil) { onRoute(.startDay(day)) }
            case .noProgram, .ended:
                PrimaryButton("Build a program", systemImage: "list.bullet") { onRoute(.programs) }
                HStack(spacing: Space.s2) {
                    SecondaryButton("Empty workout", systemImage: "plus") { onRoute(.startWorkout) }
                    SecondaryButton("Ask your AI", systemImage: "sparkles") { onRoute(hasAI ? .programs : .connectAI) }
                }
            case .rest, .done, .startsLater:
                HStack(spacing: Space.s2) {
                    SecondaryButton("Train anyway", systemImage: "play.fill") { onRoute(.startWorkout) }
                    SecondaryButton("See program") { onRoute(.programs) }
                }
            }
        }
    }
}
