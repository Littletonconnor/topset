import DesignSystem
import Foundation
import SwiftUI

/// The rest between sets: one glass bar under the thumb whose own background
/// is the progress, a rounded blue fill that shrinks to the left inside it.
/// Three things: the time, +15 s and Skip. The next set is in its card above,
/// so the bar names it only when another lift is on screen, and then it also
/// has that set's Log. Tap it for the big timer with ±15 and presets; swipe it
/// down and it shrinks into a small pill in the corner, tap the pill to grow
/// it back. In the last ten seconds the fill deepens; at zero the bar turns
/// blue in place and says Go, then leaves. The bar, the pill
/// and the blue bar are one piece of glass that changes shape. At the largest
/// text sizes the button drops to a row of its own, so nothing is cut off.
struct RestDock: View {
    enum Phase: Equatable {
        case resting(endsAt: Date, totalSeconds: Int)
        case over(since: Date)
        /// A superset's lift was logged and its partner is next: Go, no timer.
        case superset
    }

    let phase: Phase
    /// What comes next: "Back Squat" and "Set 2 · 240 × 4 @ 8".
    let upNext: UpNext?
    /// "Log set 2", when rest is over and there's a set to log.
    let logTitle: String?
    /// The next set's card is on the page, so nothing here repeats it.
    let nextIsHere: Bool
    @Binding var tucked: Bool
    let onAdd: () -> Void
    let onSkip: () -> Void
    let onOpen: () -> Void
    let onLogNext: () -> Void
    let onDismiss: () -> Void

    /// How long the "over" bar stays before it hides itself.
    static let overLimit: TimeInterval = 300
    static let hotSeconds = 10
    /// How long the bar stays blue with Go once rest is over, before it
    /// settles back to glass.
    static let blueSeconds = 3
    static let height: CGFloat = 64
    /// Skip and Log sit this far inside the bar on every side, so their
    /// corners run parallel to the bar's.
    static let inset: CGFloat = 8

    @Namespace var glass
    @Environment(\.dynamicTypeSize) private var typeSize
    var stacked: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        GlassEffectContainer {
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                switch phase {
                case .resting(let endsAt, let total):
                    let remaining = endsAt.timeIntervalSince(context.date)
                    if tucked {
                        RestPill(
                            seconds: Self.seconds(remaining),
                            fraction: Self.fraction(remaining, of: total),
                            glass: glass
                        ) { tucked = false }
                    } else {
                        resting(remaining: remaining, total: total)
                    }
                case .over(let since):
                    let settled = context.date.timeIntervalSince(since) >= TimeInterval(Self.blueSeconds)
                    Group {
                        if nextIsHere {
                            go(label: String(localized: "Rest over"))
                        } else if settled {
                            calm(lead: String(localized: "Go"), label: String(localized: "Rest over"))
                        } else {
                            blue(label: String(localized: "Rest over"))
                        }
                    }
                    .motion(.layout, value: settled)
                case .superset:
                    if nextIsHere {
                        go(label: String(localized: "Superset, no rest"))
                    } else {
                        calm(lead: String(localized: "Go"), label: String(localized: "Superset · no rest"))
                    }
                }
            }
        }
        .motion(.layout, value: tucked)
        .motion(.layout, value: phase)
        // A bar over the page: past this size it would hide the set it is for.
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
    }

    private func resting(remaining: TimeInterval, total: Int) -> some View {
        let seconds = Self.seconds(remaining)
        let hot = seconds <= Self.hotSeconds
        return row {
            Button(action: onOpen) {
                HStack(spacing: Space.s3) {
                    Text(verbatim: Self.clock(seconds))
                        .numberStyle(.xl)
                        .foregroundStyle(Palette.ink)
                        .contentTransition(.numericText(countsDown: true))
                        .lineLimit(1)
                        .fixedSize()
                        .frame(minWidth: 64, alignment: .leading)
                    if !nextIsHere, let upNext {
                        next(label: String(localized: "Rest, then"), line: upNext.lift)
                            .foregroundStyle(Palette.ink)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityText(seconds))
            .accessibilityHint("Opens the rest timer. Swipe down to tuck it away.")
            HStack(spacing: Space.s2) {
                if nextIsHere {
                    button("+15 s", action: onAdd).accessibilityLabel("Rest 15 seconds more")
                }
                button("Skip", action: onSkip).accessibilityLabel("Skip rest")
            }
        }
        .barSize(stacked: stacked)
        .background(alignment: .leading) {
            RestFill(fraction: Self.fraction(remaining, of: total), hot: hot)
        }
        .clipShape(shape)
        .glassEffect(.regular.interactive(), in: shape)
        .glassEffectID(Self.glassID, in: glass)
        .padding(.horizontal, Space.s3)
        .gesture(swipeDown { tucked = true })
        .accessibilityAction(named: "Tuck away") { tucked = true }
        .motion(.tap, value: hot)
        .motionTransition(.slide(.bottom))
    }

    private func button(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(.callout, weight: .semibold)).monospacedDigit()
                .foregroundStyle(Palette.ink)
                .fixedSize()
                .padding(.horizontal, Space.s4)
                .barButton(stacked: stacked)
                .background(Palette.fillControlStrong, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }

    static let glassID = "rest"

    static func seconds(_ remaining: TimeInterval) -> Int {
        max(0, Int(remaining.rounded(.up)))
    }

    /// How much of the rest is left, 0 to 1.
    static func fraction(_ remaining: TimeInterval, of total: Int) -> Double {
        total > 0 ? min(1, max(0, remaining / Double(total))) : 0
    }

    /// "1:52".
    static func clock(_ seconds: Int) -> String {
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
}

/// The bits every state of the bar shares.
extension RestDock {
    /// The time and what's next beside the button, or above it at the largest text sizes.
    var row: AnyLayout {
        stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s2))
            : AnyLayout(HStackLayout(spacing: Space.s3))
    }

    var shape: AnyShape {
        stacked ? AnyShape(RoundedRectangle(cornerRadius: Radius.dock)) : AnyShape(Capsule())
    }

    func swipeDown(_ action: @escaping () -> Void) -> some Gesture {
        DragGesture(minimumDistance: 20).onEnded { value in
            if value.translation.height > 30 { action() }
        }
    }

    /// A small label over the set: "Rest, then" over "Set 2 · 240 × 4 @ 8". On
    /// the blue bar both lines take the bar's white ink.
    func next(label: String, line: String?) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: label)
                .font(.topsetFootnote)
                .monospacedDigit()
                .opacity(0.8)
            if let line {
                Text(verbatim: line)
                    .font(.system(.subheadline, weight: .semibold)).monospacedDigit()
                    .minimumScaleFactor(0.75)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.75)
    }

    private func accessibilityText(_ seconds: Int) -> String {
        let left =
            seconds == 1
            ? String(localized: "Rest, 1 second left") : String(localized: "Rest, \(seconds) seconds left")
        guard let upNext else { return left }
        return "\(left), \(String(localized: "then")) \(upNext.lift), \(upNext.set)"
    }
}

extension View {
    /// The bar's own size: one fixed height with its button inset, or as tall as its two rows need.
    @ViewBuilder
    func barSize(stacked: Bool) -> some View {
        if stacked {
            padding(Space.s3)
        } else {
            padding(.leading, Space.s5).padding(.trailing, RestDock.inset).frame(height: RestDock.height)
        }
    }

    /// Skip, Log and Close: inset in the bar, or the full width of their own row.
    func barButton(stacked: Bool) -> some View {
        frame(maxWidth: stacked ? .infinity : nil, minHeight: RestDock.height - 2 * RestDock.inset)
    }
}
