import DesignSystem
import Foundation
import SwiftUI

/// The rest between sets: one glass bar under the thumb whose own background
/// is the progress, a faint blue fill that drains to the left. Three things:
/// the time, the set that's next, Skip. Tap it for the big timer with ±15 and
/// presets; swipe it down to tuck it into a small time pill, tap the pill to
/// bring it back. In the last ten seconds the time turns blue; at zero the
/// whole bar goes solid blue, says Go, and Skip becomes the next set's Log.
struct RestDock: View {
    enum Phase: Equatable {
        case resting(endsAt: Date, totalSeconds: Int)
        case over(since: Date)
        /// A superset's lift was logged and its partner is next: Go, no timer.
        case superset
    }

    let phase: Phase
    /// What comes next: "Back Squat" and "Set 2 · 240 × 4".
    let upNext: (lift: String, set: String)?
    /// "Log set 2", when rest is over and there's a set to log.
    let logTitle: String?
    @Binding var tucked: Bool
    let onSkip: () -> Void
    let onOpen: () -> Void
    let onLogNext: () -> Void
    let onDismiss: () -> Void

    /// How long the "over" bar stays before it hides itself.
    static let overLimit: TimeInterval = 300
    static let hotSeconds = 10
    static let height: CGFloat = 64

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { context in
            switch phase {
            case .resting(let endsAt, let total):
                let remaining = endsAt.timeIntervalSince(context.date)
                if tucked {
                    RestPill(seconds: max(0, Int(remaining.rounded(.up)))) { tucked = false }
                } else {
                    resting(remaining: remaining, total: total)
                }
            case .over(let since):
                over(label: String(localized: "\(Self.clock(Int(context.date.timeIntervalSince(since)))) over"))
            case .superset:
                over(label: String(localized: "Superset · no rest"))
            }
        }
        .motion(.layout, value: tucked)
        .motion(.layout, value: phase)
    }

    private func resting(remaining: TimeInterval, total: Int) -> some View {
        let seconds = max(0, Int(remaining.rounded(.up)))
        let fraction = total > 0 ? min(1, max(0, remaining / Double(total))) : 0
        let hot = seconds <= Self.hotSeconds
        return HStack(spacing: Space.s3) {
            Button(action: onOpen) {
                HStack(spacing: Space.s3) {
                    Text(verbatim: Self.clock(seconds))
                        .numberStyle(.lg)
                        .fontWeight(.semibold)
                        .foregroundStyle(hot ? Palette.accentText : Palette.ink)
                        .contentTransition(.numericText(countsDown: true))
                        .lineLimit(1)
                        .fixedSize()
                        .frame(minWidth: 68, alignment: .leading)
                    next(label: String(localized: "Next"))
                        .foregroundStyle(Palette.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityText(seconds))
            .accessibilityHint("Opens the rest timer. Swipe down to tuck it away.")
            Button(action: onSkip) {
                Text("Skip")
                    .font(.system(.callout, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, Space.s5)
                    .frame(minHeight: 48)
                    .background(Palette.fillControlStrong, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Skip rest")
        }
        .padding(.leading, Space.s5)
        .padding(.trailing, Space.s2)
        .frame(height: Self.height)
        .background(alignment: .leading) {
            GeometryReader { proxy in
                Rectangle()
                    .fill(Palette.accent.opacity(0.2))
                    .overlay(alignment: .trailing) { Rectangle().fill(Palette.accentText).frame(width: 2) }
                    .frame(width: proxy.size.width * fraction)
            }
            .accessibilityHidden(true)
        }
        .clipShape(.capsule)
        .glassEffect(.regular, in: .capsule)
        .overlay {
            Capsule().strokeBorder(hot ? Palette.accentText : .clear, lineWidth: 1.5).allowsHitTesting(false)
        }
        .padding(.horizontal, Space.s3)
        .gesture(swipeDown { tucked = true })
        .accessibilityAction(named: "Tuck away") { tucked = true }
        .motion(.tap, value: hot)
        .motionTransition(.slide(.bottom))
    }

    /// "1:52".
    static func clock(_ seconds: Int) -> String {
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
}

/// Rest's up, and the bits both bars share.
extension RestDock {
    private func over(label: String) -> some View {
        HStack(spacing: Space.s3) {
            Button(action: onOpen) {
                HStack(spacing: Space.s3) {
                    Text("Go")
                        .numberStyle(.lg)
                        .fontWeight(.bold)
                        .fixedSize()
                    next(label: label)
                }
                .foregroundStyle(Palette.onAccent)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            Button(action: logTitle == nil ? onDismiss : onLogNext) {
                Group {
                    if let logTitle {
                        Label(logTitle, glyph: "checkmark")
                    } else {
                        Text("Close")
                    }
                }
                .font(.system(.callout, weight: .semibold))
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(Palette.accentText)
                .padding(.horizontal, Space.s4)
                .frame(minHeight: 48)
                .background(Palette.onAccent, in: .capsule)
                .shadow(color: .black.opacity(0.14), radius: 4, y: 2)
                .contentShape(.capsule)
                // A white capsule with blue ink on the blue bar, in both modes.
                .environment(\.colorScheme, .light)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, Space.s6)
        .padding(.trailing, Space.s2)
        .frame(height: Self.height)
        .background(Palette.accent, in: .capsule)
        .shadow(color: .black.opacity(0.18), radius: 14, y: 8)
        .padding(.horizontal, Space.s3)
        .gesture(swipeDown(onDismiss))
        .accessibilityAction(named: "Close", onDismiss)
    }

    private func swipeDown(_ action: @escaping () -> Void) -> some Gesture {
        DragGesture(minimumDistance: 20).onEnded { value in
            if value.translation.height > 30 { action() }
        }
    }

    private func next(label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: label)
                .font(.topsetMicro).textCase(.uppercase).tracking(0.6)
                .monospacedDigit()
                .opacity(0.7)
            if let upNext {
                Text(verbatim: upNext.set)
                    .font(.topsetFootnote.weight(.semibold)).monospacedDigit()
            }
        }
        .lineLimit(1)
    }

    private func accessibilityText(_ seconds: Int) -> String {
        let left = String(localized: "Rest, \(seconds) seconds left")
        guard let upNext else { return left }
        return "\(left). \(String(localized: "Next")): \(upNext.lift), \(upNext.set)"
    }
}

/// The rest bar tucked away: just the time in a small glass pill at the
/// bottom trailing corner. Tap it to bring the bar back.
struct RestPill: View {
    let seconds: Int
    let onExpand: () -> Void

    var body: some View {
        Button(action: onExpand) {
            Label {
                Text(verbatim: RestDock.clock(seconds)).monospacedDigit()
            } icon: {
                Image(glyph: "timer")
            }
            .font(.system(.callout, weight: .semibold))
            .foregroundStyle(seconds <= RestDock.hotSeconds ? Palette.accentText : Palette.ink)
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.min)
            .glassEffect(.regular, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.horizontal, Space.s4)
        .accessibilityLabel("Rest, \(seconds) seconds left")
        .accessibilityHint("Shows the rest bar")
        .motionTransition(.pop(.bottomTrailing))
    }
}
