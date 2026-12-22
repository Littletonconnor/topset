import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// Next workout, small: a label, the workout, one line under it, and at the
/// bottom the lift that comes first or next.
struct TodaySmall: View {
    let state: TodayState
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetLabel(text: state.eyebrow(now: now), accent: true)
            Text(verbatim: state.title)
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.top, 2)
            Text(verbatim: state.detail)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .lineLimit(1)
            Spacer(minLength: Space.s1)
            footer
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder private var footer: some View {
        switch state {
        case .running(let running):
            if let id = running.exerciseID, let name = running.exercise {
                ExerciseLine(id: id, name: name, detail: running.figure ?? "", current: true)
            }
        case .done(let done):
            if let top = done.topSet { caption(top: "Top set", bottom: top) }
        case .today(let session), .later(let session):
            if let first = session.exercises.first {
                ExerciseLine(id: first.id, name: first.name, detail: first.load ?? first.target)
            }
        case .noProgram:
            WidgetCapsule(title: "Start", systemImage: "plus")
        case .finished:
            EmptyView()
        }
    }

    private func caption(top: String, bottom: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: top).font(.topsetMicro).foregroundStyle(Palette.ink2)
            Text(verbatim: bottom).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink)
        }
        .lineLimit(1)
    }
}
