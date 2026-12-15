import DesignSystem
import SwiftUI
import Training

/// Am I sleeping enough? Last night's sleep and HRV against the lifter's own
/// usual, from Apple Health. Plain facts, never a score.
struct RecoveryWidget: View {
    let data: HomeData
    let size: WidgetSizeClass
    let onConnect: () -> Void

    var body: some View {
        WidgetTile(
            label: "Sleep", systemImage: "moon.fill", tint: Palette.dataSleep, size: size, corner: "Last night",
            verdict: verdict
        ) {
            if let night = data.lastNight, night.sleep != nil || night.hrv != nil {
                HStack(alignment: .top, spacing: Space.s5) {
                    if let sleep = night.sleep {
                        fact(Self.hours(sleep.value), unit: nil, label: "Sleep", tint: Palette.dataSleep)
                    }
                    if size != .small, let hrv = night.hrv {
                        fact(
                            hrv.value.formatted(.number.precision(.fractionLength(0))), unit: "ms", label: "HRV",
                            tint: Palette.dataHRV)
                    }
                }
            } else {
                EmptyWidgetBody(
                    sentence: "Sleep and HRV from Apple Health show here.", fix: ("Connect Health", onConnect))
            }
        }
    }

    private func fact(_ value: String, unit: String?, label: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            WidgetNumber(value: value, unit: unit)
            Text(label).font(.topsetFootnote.weight(.semibold)).foregroundStyle(tint)
        }
    }

    private var verdict: Verdict? {
        guard let note = data.lastNight?.sleep?.note ?? data.lastNight?.hrv?.note else { return nil }
        if note.contains("under") || note.contains("below") { return .attention("Under usual") }
        if note.contains("Learning") { return .neutral("Learning") }
        return .up("Usual")
    }

    /// "7h 40m".
    static func hours(_ minutes: Double) -> String {
        let total = Int(minutes.rounded())
        return "\(total / 60)h \(total % 60)m"
    }
}

/// Where is my weight heading? The latest weigh-in and its trend.
struct BodyweightWidget: View {
    let data: HomeData
    let size: WidgetSizeClass

    var body: some View {
        WidgetTile(
            label: "Bodyweight", systemImage: "figure", tint: Palette.dataBody, size: size, verdict: verdict,
            opens: true
        ) {
            if let latest = data.weighIns.last {
                HStack(alignment: .bottom, spacing: Space.s4) {
                    WidgetNumber(value: Self.oneDecimal(latest), unit: WeightUnit.current.symbol)
                    if size != .small, data.weighIns.count > 1 { StrengthLine(points: data.weighIns) }
                }
            } else {
                EmptyWidgetBody(sentence: "Log a weigh-in, or let Apple Health fill it in.")
            }
        }
    }

    private var verdict: Verdict? {
        guard let first = data.weighIns.first, let last = data.weighIns.last, data.weighIns.count > 2 else {
            return nil
        }
        let change = last - first
        let amount = Self.oneDecimal(abs(change))
        let sign = change > 0 ? "+" : "−"
        return abs(change) < 1 ? .neutral("Steady") : .neutral("\(sign)\(amount) \(WeightUnit.current.symbol)")
    }

    /// A bodyweight in the lifter's unit to one decimal: "182.4".
    static func oneDecimal(_ pounds: Double) -> String {
        WeightUnit.current.fromPounds(pounds).formatted(.number.precision(.fractionLength(1)))
    }
}

/// How far to my target? One goal's progress, gold the day it is reached.
struct GoalWidget: View {
    let goal: GoalProgress?
    let size: WidgetSizeClass
    let onAdd: () -> Void

    var body: some View {
        WidgetTile(
            label: "Goal", systemImage: "flag.fill", tint: Palette.accentText, size: size, verdict: verdict,
            event: goal?.reached ?? false
        ) {
            if let goal {
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(goal.title).font(.topsetHeadline).lineLimit(1)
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
                EmptyWidgetBody(sentence: "Set a target lift or bodyweight.", fix: ("Set a goal", onAdd))
            }
        }
    }

    private var verdict: Verdict? {
        guard let goal else { return nil }
        if goal.reached { return .up("Reached") }
        guard let current = goal.currentLb else { return .neutral("No estimate yet") }
        let left = max(0, goal.targetLb - current)
        return .neutral("\(loadLabel(left, whole: true)) to go")
    }
}
