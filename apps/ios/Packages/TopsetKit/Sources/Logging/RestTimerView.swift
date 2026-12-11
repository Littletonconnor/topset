import DesignSystem
import SwiftUI

/// The rest countdown with 15-second nudges. It starts when a set is logged;
/// at zero it reads "Next set" in accent and never advances on its own.
struct RestTimerView: View {
    let endsAt: Date
    let totalSeconds: Int
    let onAdjust: (Int) -> Void

    var body: some View {
        HStack(spacing: Space.s3) {
            nudge(-15)
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                countdown(remaining: endsAt.timeIntervalSince(context.date))
            }
            nudge(15)
        }
    }

    private func countdown(remaining: TimeInterval) -> some View {
        let seconds = max(0, Int(remaining.rounded(.up)))
        let fraction = totalSeconds > 0 ? min(1, max(0, remaining / Double(totalSeconds))) : 0
        return VStack(alignment: .leading, spacing: Space.s1) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                SectionLabel(seconds == 0 ? "Go" : "Rest", accent: seconds == 0)
                Text(verbatim: seconds == 0 ? "Next set" : clock(seconds))
                    .numberStyle(seconds == 0 ? .sm : .lg)
                    .foregroundStyle(seconds == 0 ? Palette.accentText : Palette.ink)
                    .contentTransition(.numericText(countsDown: true))
            }
            Capsule()
                .fill(Palette.fillControl)
                .frame(height: 4)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule().fill(Palette.accent).frame(width: proxy.size.width * fraction)
                    }
                }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(seconds == 0 ? "Rest over" : "Rest, \(seconds) seconds left")
    }

    private func nudge(_ seconds: Int) -> some View {
        Button {
            onAdjust(seconds)
        } label: {
            Text(verbatim: seconds < 0 ? "−\(-seconds)" : "+\(seconds)")
                .font(.topsetHeadline)
                .monospacedDigit()
                .foregroundStyle(Palette.ink)
                .frame(width: HitTarget.gym, height: HitTarget.gym)
                .background(Palette.fillControl, in: .rect(cornerRadius: Radius.md))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(seconds < 0 ? "Rest 15 seconds less" : "Rest 15 seconds more")
    }

    private func clock(_ seconds: Int) -> String {
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
}
