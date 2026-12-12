import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The middle row: the set in big type with its target and last time, or
/// the rest counting down over its draining bar.
struct LiveFigure: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        switch phase {
        case .resting(let span):
            VStack(spacing: Space.s1) {
                HStack(alignment: .lastTextBaseline) {
                    Text(timerInterval: span, countsDown: true)
                        .font(.liveNumber)
                        .foregroundStyle(Palette.accentText)
                    Spacer(minLength: Space.s2)
                    detail(top: String(localized: "Next"), bottom: state.next?.figure, emphasised: true)
                }
                RestBar(span: span)
            }
        case .restOver(let since):
            HStack(alignment: .lastTextBaseline) {
                Text(verbatim: state.next?.figure ?? "").font(.liveNumber).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                // Counts up from the end of the rest: how long you've been over.
                Text("Over \(Text(since, style: .timer))")
                    .font(.topsetFootnote.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Palette.accentText)
            }
        case .ready:
            HStack(alignment: .lastTextBaseline) {
                Text(verbatim: state.next?.figure ?? "")
                    .font(.liveNumber)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: Space.s2)
                detail(
                    top: state.next?.target,
                    bottom: state.next?.lastTime.map { String(localized: "Last time \($0)") }, emphasised: false)
            }
        case .allLogged:
            HStack(alignment: .lastTextBaseline) {
                Text(verbatim: "\(state.setsDone)").font(.liveNumber).foregroundStyle(Palette.ink)
                Text(verbatim: String(localized: "of \(state.setsTotal) sets"))
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink2)
                Spacer(minLength: 0)
            }
        case .empty:
            Text("Add the first exercise in Topset. Its sets will show here.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func detail(top: String?, bottom: String?, emphasised: Bool) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            if let top {
                Text(verbatim: top).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            if let bottom {
                Text(verbatim: bottom)
                    .font(emphasised ? .topsetTitle3 : .topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(emphasised ? Palette.ink : Palette.ink2)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .multilineTextAlignment(.trailing)
    }
}

/// The sets done as a ring, for the Dynamic Island.
struct SetsRing: View {
    let state: WorkoutActivityAttributes.ContentState
    let size: CGFloat

    var body: some View {
        if state.isEmpty {
            StackMark(size: size)
        } else {
            let done = Double(min(state.setsDone, state.setsTotal)) / Double(max(state.setsTotal, 1))
            ZStack {
                Circle().stroke(Palette.accentText.opacity(0.25), lineWidth: size * 0.12)
                Circle()
                    .trim(from: 0, to: done)
                    .stroke(Palette.accentText, style: StrokeStyle(lineWidth: size * 0.12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .padding(size * 0.06)
            .frame(width: size, height: size)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: state.progressText))
        }
    }
}

/// The right of the compact island: the rest left in blue, "Go" once it's
/// over, otherwise the next set.
struct CompactTrailing: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        switch phase {
        case .resting(let span):
            Text(timerInterval: span, countsDown: true)
                .font(.compactNumber)
                .foregroundStyle(Palette.accentText)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 48)
        case .restOver:
            Text("Go").font(.compactNumber).foregroundStyle(Palette.accentText)
        case .ready:
            Text(verbatim: state.next?.figure ?? "")
                .font(.compactNumber)
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: 72)
        case .allLogged:
            Image(systemName: "checkmark").font(.compactNumber).foregroundStyle(Palette.accentText)
        case .empty:
            EmptyView()
        }
    }
}
