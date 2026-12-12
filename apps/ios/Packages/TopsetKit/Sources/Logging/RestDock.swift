import DesignSystem
import SwiftUI

/// The rest between sets, in the Log button's place: a ring that empties,
/// the time left big enough to read from the bench, ±15 s and Skip. The
/// lifter's next tap is always in the same spot.
struct RestDock: View {
    let endsAt: Date
    let totalSeconds: Int
    /// "Next · set 3 · 235 × 6", under the clock.
    let upNext: String?
    let onAdjust: (Int) -> Void
    let onSkip: () -> Void

    var body: some View {
        HStack(spacing: Space.s3) {
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                clock(remaining: endsAt.timeIntervalSince(context.date))
            }
            Spacer(minLength: 0)
            nudge(-15)
            nudge(15)
            Button(action: onSkip) {
                Text("Skip")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.onAccent)
                    .frame(minWidth: 72, minHeight: HitTarget.gym)
                    .background(Palette.accent, in: .capsule)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Skip rest")
        }
        .frame(minHeight: HitTarget.primary)
    }

    private func clock(remaining: TimeInterval) -> some View {
        let seconds = max(0, Int(remaining.rounded(.up)))
        let fraction = totalSeconds > 0 ? min(1, max(0, remaining / Double(totalSeconds))) : 0
        return HStack(spacing: Space.s3) {
            ZStack {
                Circle().stroke(Palette.fillControl, lineWidth: 5)
                Circle()
                    .trim(from: 0, to: fraction)
                    .stroke(Palette.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: Self.clock(seconds))
                    .numberStyle(.lg)
                    .foregroundStyle(Palette.ink)
                    .contentTransition(.numericText(countsDown: true))
                Text(verbatim: upNext ?? String(localized: "Rest"))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rest, \(seconds) seconds left")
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
                .background(Palette.fillControl, in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(seconds < 0 ? "Rest 15 seconds less" : "Rest 15 seconds more")
    }

    /// "1:52".
    static func clock(_ seconds: Int) -> String {
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
}
