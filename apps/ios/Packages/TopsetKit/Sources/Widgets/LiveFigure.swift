import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The top row: on the left which set and its figure in big type, on the
/// right the rest counting down in blue, how long you've been over, or the
/// target and last time.
struct LiveFigure: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        switch phase {
        case .resting(let span):
            row {
                Text(timerInterval: span, countsDown: true).font(.liveNumber).foregroundStyle(Palette.accentText)
            } label: {
                Text("Rest")
            }
        case .restOver(let since):
            // Counts up from the end of the rest: how long you've been over.
            row {
                Text("+\(Text(since, style: .timer))").font(.liveNumber).foregroundStyle(Palette.accentText)
            } label: {
                Text("Rest over").foregroundStyle(Palette.accentText)
            }
        case .ready:
            row {
                Text(verbatim: state.next?.lastTime.map { String(localized: "Last \($0)") } ?? "")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            } label: {
                Text(verbatim: state.next?.target ?? "")
            }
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

    /// The set on the left; a small label over a value on the right.
    private func row(@ViewBuilder value: () -> some View, @ViewBuilder label: () -> some View) -> some View {
        HStack(alignment: .lastTextBaseline, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: state.next?.title ?? state.name).font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
                Text(verbatim: state.next?.figure ?? "")
                    .font(.liveNumber)
                    .foregroundStyle(Palette.ink)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 0) {
                label().font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                value().monospacedDigit().minimumScaleFactor(0.7)
            }
            .multilineTextAlignment(.trailing)
        }
        .lineLimit(1)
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
