import DesignSystem
import Foundation
import SwiftUI

/// The rest between sets: a small black capsule floating over the bottom of
/// the workout, like the Dynamic Island and the Live Activity. A ring that
/// drains, the time, the set that's next, and Skip. Tap it for the big timer
/// with ±15 and presets. In the last ten seconds the time turns volt; at zero
/// the ring fills, the time says Go and Skip becomes the next set's Log
/// button, counting how long you've been over.
struct RestDock: View {
    enum Phase: Equatable {
        case resting(endsAt: Date, totalSeconds: Int)
        case over(since: Date)
    }

    let phase: Phase
    /// What comes next: "Back Squat" over "Set 2 · 240 × 4".
    let upNext: (lift: String, set: String)?
    /// "Log set 2", when rest is over and there's a set to log.
    let logTitle: String?
    let onSkip: () -> Void
    let onOpen: () -> Void
    let onLogNext: () -> Void
    let onDismiss: () -> Void

    /// How long the "over" capsule stays before it hides itself.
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
        .padding(.leading, Space.s2)
        .padding(.trailing, Space.s2)
        .frame(height: 58)
        .background(Palette.surface2, in: .capsule)
        .overlay { Capsule().strokeBorder(Palette.separator, lineWidth: 0.5) }
        .shadow(color: .black.opacity(0.35), radius: 17, y: 14)
        // The island is always dark, in light mode too, like the Dynamic Island.
        .environment(\.colorScheme, .dark)
        .animation(.snappy, value: phase)
    }

    private func resting(remaining: TimeInterval, total: Int) -> some View {
        let seconds = max(0, Int(remaining.rounded(.up)))
        let fraction = total > 0 ? min(1, max(0, remaining / Double(total))) : 0
        let hot = seconds <= Self.hotSeconds
        return HStack(spacing: Space.s3) {
            Button(action: onOpen) {
                HStack(spacing: Space.s3) {
                    ring(fraction)
                    Text(verbatim: Self.clock(seconds))
                        .numberStyle(.lg)
                        .fontWeight(.semibold)
                        .foregroundStyle(hot ? Palette.accentText : Palette.ink)
                        .contentTransition(.numericText(countsDown: true))
                        .lineLimit(1)
                        .fixedSize()
                    next
                }
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityText(seconds))
            .accessibilityHint("Opens the rest timer")
            button(Text("Skip"), prominent: false, action: onSkip)
                .accessibilityLabel("Skip rest")
        }
        .animation(.snappy, value: hot)
    }

    private func over(seconds: Int) -> some View {
        HStack(spacing: Space.s3) {
            Button(action: onOpen) {
                HStack(spacing: Space.s3) {
                    ring(1)
                    Text("Go")
                        .numberStyle(.lg)
                        .fontWeight(.bold)
                        .foregroundStyle(Palette.accentText)
                        .fixedSize()
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(Self.clock(seconds)) over")
                            .font(.caption.weight(.medium)).monospacedDigit()
                            .foregroundStyle(Palette.ink2)
                        if let upNext {
                            Text(verbatim: upNext.set)
                                .font(.caption.weight(.semibold)).monospacedDigit()
                                .foregroundStyle(Palette.ink)
                        }
                    }
                    .lineLimit(1)
                }
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .contextMenu {
                Button("Close", systemImage: "xmark", action: onDismiss)
            }
            if let logTitle {
                button(Text(logTitle), prominent: true, action: onLogNext)
            } else {
                button(Text("Close"), prominent: false, action: onDismiss)
            }
        }
        .overlay {
            Capsule().strokeBorder(Palette.accentText, lineWidth: 1.5).padding(-Space.s2).allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var next: some View {
        if let upNext {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: upNext.lift)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Palette.ink2)
                Text(verbatim: upNext.set)
                    .font(.caption.weight(.semibold)).monospacedDigit()
                    .foregroundStyle(Palette.ink)
            }
            .lineLimit(1)
            .frame(maxWidth: 130, alignment: .leading)
        }
    }

    private func ring(_ fraction: Double) -> some View {
        ZStack {
            Circle().stroke(Palette.fillControlStrong, lineWidth: 4)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(Palette.accentText, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 40, height: 40)
        .accessibilityHidden(true)
    }

    private func button(_ label: Text, prominent: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label
                .font(.system(.callout, weight: .semibold))
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(prominent ? Palette.onAccent : Palette.ink)
                .padding(.horizontal, Space.s4)
                .frame(minHeight: 42)
                .background(prominent ? Palette.accent : Palette.fillControlStrong, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }

    private func accessibilityText(_ seconds: Int) -> String {
        let left = String(localized: "Rest, \(seconds) seconds left")
        guard let upNext else { return left }
        return "\(left). \(String(localized: "Next")): \(upNext.lift), \(upNext.set)"
    }

    /// "1:52".
    static func clock(_ seconds: Int) -> String {
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
}
