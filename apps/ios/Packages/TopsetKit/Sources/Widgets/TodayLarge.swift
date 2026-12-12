import Activities
import DesignSystem
import SwiftUI

/// Next workout, large: the whole day, one row per exercise, and the week
/// underneath. Other states use the small layout.
struct TodayLarge: View {
    let state: TodayState
    let week: WidgetSnapshot.Week
    let now: Date

    var body: some View {
        if case .today(let session) = state {
            VStack(alignment: .leading, spacing: Space.s2) {
                header
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(session.exercises.prefix(5).enumerated()), id: \.offset) { index, exercise in
                        if index > 0 { Divider().overlay(Palette.separator) }
                        ExerciseLine(id: exercise.id, name: exercise.name, detail: TodayState.line(exercise), size: 36)
                            .padding(.vertical, 6)
                    }
                }
                Spacer(minLength: 0)
                HStack(spacing: Space.s3) {
                    Text(verbatim: "This week").font(.topsetFootnote).foregroundStyle(Palette.ink3)
                    WeekDots(week: week, now: now)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            TodaySmall(state: state, now: now)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 0) {
                WidgetLabel(text: state.eyebrow(now: now), accent: true)
                Text(verbatim: state.title).font(.topsetTitle2).foregroundStyle(Palette.ink).lineLimit(1)
                Text(verbatim: state.detail(now: now)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            WidgetCapsule(title: "Start", systemImage: "play.fill")
        }
    }
}
