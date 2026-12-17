import Activities
import ActivityKit
import DesignSystem
import SwiftUI
import WidgetKit

/// The top row. While a rest runs it is the timer, as the Clock app draws
/// one: a draining ring, "Rest", and the time left in big blue digits. At
/// zero the ring fills and the time counts up in grey, because the set
/// under it is now what matters. With no rest, the next set takes the row.
struct LiveFigure: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        switch phase {
        case .resting(let span):
            HStack(spacing: Space.s3) {
                RestRing(span: span, size: 50, symbol: true)
                label(Text("Rest"), detail: state.restLength, tint: Palette.ink2)
                Spacer(minLength: 0)
                RestTime(phase: phase, font: .liveTimer)
            }
            .accessibilityElement(children: .combine)
        case .restOver:
            HStack(spacing: Space.s3) {
                FullRing(size: 50)
                label(Text("Rest over"), detail: state.upNowLine, tint: Palette.accentText)
                Spacer(minLength: 0)
                RestTime(phase: phase, font: .liveOverrun)
            }
            .accessibilityElement(children: .combine)
        case .ready:
            HStack(spacing: Space.s3) {
                LiveIcon(exerciseID: state.next?.exerciseID, size: 44)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: state.next?.heading ?? state.name)
                        .font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                    Text(verbatim: state.next?.figure ?? "")
                        .font(.liveNumber).foregroundStyle(Palette.ink).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
                LogCircle(state: state, size: 50)
            }
            .lineLimit(1)
        case .allLogged:
            HStack(alignment: .lastTextBaseline, spacing: Space.s1) {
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

    /// "Rest" over "of 2:30", or "Rest over" over "Set 3 is up".
    private func label(_ title: Text, detail: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            title.font(.topsetFootnote.weight(.semibold)).foregroundStyle(tint)
            Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .lineLimit(1)
    }
}

/// The rest left counting down in blue, or how long it has run over,
/// counting up in grey. Both are system timers, so they keep moving with
/// the app closed.
struct RestTime: View {
    let phase: WorkoutActivityAttributes.Phase
    let font: Font

    var body: some View {
        switch phase {
        case .resting(let span):
            Text(timerInterval: span, countsDown: true)
                .font(font).foregroundStyle(Palette.accentText)
                .multilineTextAlignment(.trailing).minimumScaleFactor(0.6).lineLimit(1)
        case .restOver(let since):
            Text("+\(Text(since, style: .timer))")
                .font(font).foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.trailing).minimumScaleFactor(0.6).lineLimit(1)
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
            RestTime(phase: phase, font: .compactNumber).frame(maxWidth: 48, alignment: .trailing)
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
