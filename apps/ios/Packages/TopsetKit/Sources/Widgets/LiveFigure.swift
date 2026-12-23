import Activities
import ActivityKit
import DesignSystem
import SwiftUI
import WidgetKit

/// The three lines over the sky: the lift, the one big number, and what goes
/// with it. While a rest runs the big number is the time left; otherwise it
/// is the set.
struct LiveFigure: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase
    let startedAt: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch phase {
            case .resting:
                small(Text(verbatim: state.next?.label ?? state.name))
                    .accessibilityLabel(Text("Rest, then \(state.next?.label ?? state.name)"))
                RestTime(phase: phase, font: .liveTimer, alignment: .leading)
                small(Text(verbatim: state.next?.figure ?? ""))
            case .restOver:
                small(Text(verbatim: state.upNowLine)).foregroundStyle(Palette.accentText)
                figure(Text(verbatim: state.next?.figure ?? ""))
                small(Text(verbatim: state.next?.exercise ?? state.name))
            case .ready:
                small(Text(verbatim: state.next?.label ?? state.name))
                figure(Text(verbatim: state.next?.figure ?? ""))
                if let last = state.next?.lastTime {
                    small(Text("Last time \(last)"))
                } else if let target = state.next?.target {
                    small(Text(verbatim: target))
                }
            case .allLogged:
                small(Text("All done"))
                figure(Text("^[\(state.setsDone) set](inflect: true)"))
                small(Text(startedAt, style: .timer).monospacedDigit())
            case .empty:
                Text("Pick your first lift").font(.topsetTitle2).lineLimit(2)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func small(_ words: Text) -> some View {
        words.font(.topsetCallout.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.75)
    }

    private func figure(_ words: Text) -> some View {
        words.font(.liveNumber).lineLimit(1).minimumScaleFactor(0.6)
    }
}

/// The rest left counting down, a system timer, so it keeps moving
/// with the app closed. Once rest is over it shows nothing: no time over.
struct RestTime: View {
    let phase: WorkoutActivityAttributes.Phase
    let font: Font
    var alignment = TextAlignment.trailing

    var body: some View {
        switch phase {
        case .resting(let span):
            Text(timerInterval: span, countsDown: true)
                .font(font)
                .multilineTextAlignment(alignment).minimumScaleFactor(0.6).lineLimit(1)
        default:
            EmptyView()
        }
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

/// The right of the compact island, read with the left as one piece: the
/// rest left in blue beside its ring, "Set 3" in blue once it's over beside
/// the lift's drawing, otherwise the next set.
struct CompactTrailing: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        switch phase {
        case .resting:
            RestTime(phase: phase, font: .compactNumber).foregroundStyle(Palette.accentText)
                .frame(maxWidth: 48, alignment: .trailing)
        case .restOver:
            Text(verbatim: state.upNow).font(.compactNumber).foregroundStyle(Palette.accentText).lineLimit(1)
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

/// The left of the compact island: the draining ring while resting,
/// otherwise the next lift's drawing.
struct CompactLeading: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        if case .resting(let span) = phase {
            RestRing(span: span, size: 22)
        } else {
            LiveIcon(exerciseID: state.next?.exerciseID, size: 24)
        }
    }
}
