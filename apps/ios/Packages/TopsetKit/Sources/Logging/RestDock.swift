import DesignSystem
import Foundation
import SwiftUI

/// The rest between sets: one slim bar under the thumb. The time is big,
/// fixed width and never wraps; what comes next has its own full-width line;
/// a hairline along the bottom empties as the rest runs. In the last ten
/// seconds the bar lights up. At zero it turns into the Log button for the
/// next set, in the same spot as Skip, and counts how long you've been over.
struct RestDock: View {
    enum Phase: Equatable {
        case resting(endsAt: Date, totalSeconds: Int)
        case over(since: Date)
    }

    let phase: Phase
    /// "Back Squat · set 2 · 240 × 4".
    let upNext: String?
    /// "Log set 2", when rest is over and there's a set to log.
    let logTitle: String?
    let onAdjust: (Int) -> Void
    let onSkip: () -> Void
    let onOpen: () -> Void
    let onLogNext: () -> Void
    let onDismiss: () -> Void

    /// How long the "over" bar stays before it hides itself.
    static let overLimit: TimeInterval = 300
    static let hotSeconds = 10

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            switch phase {
            case .resting(let endsAt, let total):
                resting(remaining: endsAt.timeIntervalSince(context.date), total: total)
            case .over(let since):
                over(seconds: Int(context.date.timeIntervalSince(since)))
            }
        }
    }

    private func resting(remaining: TimeInterval, total: Int) -> some View {
        let seconds = max(0, Int(remaining.rounded(.up)))
        let fraction = total > 0 ? min(1, max(0, remaining / Double(total))) : 0
        let hot = seconds <= Self.hotSeconds
        return VStack(alignment: .leading, spacing: Space.s1) {
            HStack(spacing: Space.s2) {
                Button(action: onOpen) {
                    Text(verbatim: Self.clock(seconds))
                        .numberStyle(.lg)
                        .fontWeight(.semibold)
                        .foregroundStyle(hot ? Palette.accentText : Palette.ink)
                        .contentTransition(.numericText(countsDown: true))
                        .lineLimit(1)
                        .fixedSize()
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Rest, \(seconds) seconds left")
                .accessibilityHint("Opens the rest timer")
                Spacer(minLength: 0)
                pill(Text(verbatim: "−15")) { onAdjust(-15) }
                    .accessibilityLabel("Rest 15 seconds less")
                pill(Text(verbatim: "+15")) { onAdjust(15) }
                    .accessibilityLabel("Rest 15 seconds more")
                pill(Text("Skip"), prominent: true, action: onSkip)
                    .accessibilityLabel("Skip rest")
            }
            nextLine(prefix: String(localized: "Next"))
            Capsule()
                .fill(Palette.fillControl)
                .frame(height: 3)
                .overlay(alignment: .leading) {
                    Capsule().fill(Palette.accentText).scaleEffect(x: fraction, anchor: .leading)
                }
                .padding(.top, Space.s1)
                .accessibilityHidden(true)
        }
        .padding(.leading, Space.s2)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.dock - Space.s3)
                .strokeBorder(hot ? Palette.accentText : .clear, lineWidth: 1.5)
                .padding(-Space.s2)
                .allowsHitTesting(false)
        }
        .animation(.snappy, value: hot)
    }

    private func over(seconds: Int) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack(spacing: Space.s2) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Rest’s up · \(Self.clock(seconds)) over")
                        .font(.topsetMicro).textCase(.uppercase).tracking(0.6)
                        .foregroundStyle(Palette.ink3)
                        .monospacedDigit()
                    Text("Go").font(.system(.title2, weight: .heavy)).foregroundStyle(Palette.accentText)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.callout.weight(.bold))
                        .foregroundStyle(Palette.ink2)
                        .frame(width: HitTarget.min, height: HitTarget.min)
                        .background(Palette.fillControl, in: .circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
                if let logTitle {
                    pill(Label(logTitle, systemImage: "checkmark"), prominent: true, action: onLogNext)
                }
            }
            nextLine(prefix: nil)
        }
        .padding(.leading, Space.s2)
    }

    @ViewBuilder
    private func nextLine(prefix: String?) -> some View {
        if let upNext {
            Text(verbatim: prefix.map { "\($0) · \(upNext)" } ?? upNext)
                .font(.topsetFootnote.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(Palette.ink2)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    private func pill(_ label: some View, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label
                .font(.system(.callout, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(prominent ? Palette.onAccent : Palette.ink)
                .padding(.horizontal, prominent ? Space.s4 : Space.s3)
                .frame(minWidth: 52, minHeight: HitTarget.min)
                .background(prominent ? Palette.accent : Palette.fillControl, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }

    /// "1:52".
    static func clock(_ seconds: Int) -> String {
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
}
