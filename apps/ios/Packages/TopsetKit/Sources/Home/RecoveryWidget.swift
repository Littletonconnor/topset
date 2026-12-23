import Contracts
import DesignSystem
import SwiftUI
import Training

/// Am I sleeping enough? Last night's sleep, and HRV beside it, against the
/// lifter's own usual, from Apple Health. Plain facts, never a score; the
/// verdict says how far from usual in minutes.
struct RecoveryWidget: View {
    let data: HomeData
    let size: WidgetSizeClass
    let onConnect: () -> Void

    var body: some View {
        WidgetTile(
            label: WidgetType.recovery.title, systemImage: WidgetType.recovery.systemImage, tint: Palette.dataSleep,
            size: size, corner: String(localized: "Last night"), verdict: verdict
        ) {
            if let night = data.lastNight, night.sleep != nil || night.hrv != nil {
                VStack(alignment: .leading, spacing: 2) {
                    // The card is named Sleep, so its number needs no label of its own.
                    if let sleep = night.sleep { WidgetNumber(value: Self.hours(sleep.value)) }
                    if size != .small, let hrv = night.hrv {
                        Text("HRV \(hrv.value.formatted(.number.precision(.fractionLength(0)))) ms")
                            .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    }
                }
            } else {
                EmptyWidgetBody(
                    sentence: "Sleep and HRV from Apple Health show here.", fix: ("Connect Health", onConnect),
                    outline: false)
            }
        }
    }

    private var verdict: Verdict? { Self.verdict(data.lastNight) }

    /// Sleep's own note, "40 min under your usual", else HRV's: under is
    /// orange, a first two weeks is grey, the rest green.
    static func verdict(_ night: LastNight?) -> Verdict? {
        guard let note = night?.sleep?.note ?? night?.hrv?.note else { return nil }
        if note.contains("under") || note.contains("Below") { return .attention(note) }
        if note.contains("Learning") { return .neutral(note) }
        return .up(note)
    }

    /// "7h 40m".
    static func hours(_ minutes: Double) -> String {
        let total = Int(minutes.rounded())
        return "\(total / 60)h \(total % 60)m"
    }
}

/// Where is my weight heading? The latest weigh-in and its line, and the
/// change in words since the first weigh-in drawn: "Down 2.1 lb since Nov 28".
struct BodyweightWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: WidgetType.bodyweight.title, systemImage: WidgetType.bodyweight.systemImage, tint: Palette.dataBody,
            size: size, verdict: verdict, opens: true
        ) {
            if let latest = data.weighIns.last {
                HStack(alignment: .bottom, spacing: Space.s4) {
                    WidgetNumber(value: Self.oneDecimal(latest), unit: WeightUnit.current.symbol)
                    if size != .small, data.weighIns.count > 1 { StrengthLine(points: data.weighIns) }
                }
            } else {
                EmptyWidgetBody(sentence: "Log a weigh-in, or let Apple Health fill it in.", outline: false)
            }
        }
    }

    private var verdict: Verdict? { Self.verdict(data.weighIns, since: data.weighInsSince) }

    /// "Down 2.1 lb since Nov 28", or "Steady since Nov 28" inside a pound.
    /// Grey either way: whether a change is good depends on the lifter's goal.
    static func verdict(_ weighIns: [Double], since: Date?) -> Verdict? {
        guard let first = weighIns.first, let last = weighIns.last, weighIns.count > 2 else { return nil }
        let change = last - first
        let day =
            since.map { " " + String(localized: "since \($0.formatted(.dateTime.month(.abbreviated).day()))") } ?? ""
        if abs(change) < 1 { return .neutral(String(localized: "Steady") + day) }
        let amount = "\(oneDecimal(abs(change))) \(WeightUnit.current.symbol)"
        return .neutral((change > 0 ? String(localized: "Up \(amount)") : String(localized: "Down \(amount)")) + day)
    }

    /// A bodyweight in the lifter's unit to one decimal: "182.4".
    static func oneDecimal(_ pounds: Double) -> String {
        WeightUnit.current.fromPounds(pounds).formatted(.number.precision(.fractionLength(1)))
    }
}

/// How far to my target? One goal: where it stands now as the number, the
/// target beside it, and one bar. Gold the day it is reached.
struct GoalWidget: View {
    let goal: GoalProgress?
    let size: WidgetSizeClass
    let onAdd: () -> Void

    var body: some View {
        WidgetTile(
            label: WidgetType.goal.title, systemImage: WidgetType.goal.systemImage, tint: Palette.accentText,
            size: size, verdict: verdict, event: goal?.reached ?? false
        ) {
            if let goal {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(verbatim: Self.title(goal)).font(.topsetHeadline).lineLimit(1)
                    GeometryReader { proxy in
                        let share = min(1, (goal.currentLb ?? 0) / max(goal.targetLb, 1))
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.track)
                            Capsule().fill(goal.reached ? Palette.onRecord : Palette.accent)
                                .frame(width: proxy.size.width * share)
                        }
                    }
                    .frame(height: 8)
                }
            } else {
                EmptyWidgetBody(
                    sentence: "Set a target lift or body weight.", fix: ("Set a goal", onAdd), outline: false)
            }
        }
    }

    private var verdict: Verdict? {
        guard let goal else { return nil }
        return Self.verdict(goal)
    }

    /// "Deadlift 315 lb", in the lifter's unit.
    static func title(_ goal: GoalProgress) -> String {
        "\(goal.name) \(loadLabel(goal.targetLb, whole: true))"
    }

    /// "19 lb to go"; before there is a number, what to log first.
    static func verdict(_ goal: GoalProgress) -> Verdict {
        if goal.reached { return .up(String(localized: "Reached")) }
        guard let current = goal.currentLb else {
            return .neutral(
                goal.isBodyweight
                    ? String(localized: "Weigh in to see how far") : String(localized: "Log a heavy set to see how far")
            )
        }
        let left = max(0, goal.targetLb - current)
        return .neutral(String(localized: "\(loadLabel(left, whole: true)) to go"))
    }
}
