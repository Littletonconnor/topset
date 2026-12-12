import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// Next workout, small: what the day holds in three lines and one figure.
struct TodaySmall: View {
    let state: TodayState
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetLabel(text: state.eyebrow(now: now), accent: accent)
            Text(verbatim: state.title)
                .font(state == .noProgram ? .topsetHeadline : .topsetTitle2)
                .foregroundStyle(Palette.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .padding(.top, 2)
            Spacer(minLength: Space.s1)
            figure
            Spacer(minLength: 0)
            footer
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var accent: Bool {
        switch state {
        case .rest, .finished, .noProgram: false
        default: true
        }
    }

    @ViewBuilder private var figure: some View {
        switch state {
        case .running(let running):
            caption(running.setText.map { "Next · \($0.lowercased())" } ?? "Next set")
            Text(verbatim: running.figure ?? "–").numberStyle(.md).foregroundStyle(Palette.ink)
        case .done(let done):
            caption("Top set")
            Text(verbatim: done.topSet ?? "–").numberStyle(.md).foregroundStyle(Palette.ink)
        case .today(let session), .rest(let session):
            if let first = session.exercises.first {
                ExerciseLine(id: first.id, name: first.name, detail: TodayState.line(first))
            }
        case .finished, .noProgram:
            EmptyView()
        }
    }

    @ViewBuilder private var footer: some View {
        switch state {
        case .running(let running):
            let share = Double(running.setsDone) / Double(max(running.setsTotal, 1))
            Capsule()
                .fill(Palette.fillControlStrong)
                .frame(height: 6)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule().fill(Palette.accent).frame(width: proxy.size.width * min(share, 1))
                    }
                    .widgetAccentable()
                }
                .accessibilityLabel(Text(verbatim: "\(running.setsDone) of \(running.setsTotal) sets"))
        case .noProgram:
            WidgetCapsule(title: "Start empty", systemImage: "plus")
        default:
            caption(state.detail(now: now))
        }
    }

    private func caption(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
            .lineLimit(2)
    }
}
