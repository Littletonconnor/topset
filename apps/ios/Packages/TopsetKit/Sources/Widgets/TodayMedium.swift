import Activities
import DesignSystem
import SwiftUI

/// Next workout, medium: the day on the left, with Start or Resume when it is
/// today's, and its first three exercises on the right. Without a workout it is the small
/// layout, wider.
struct TodayMedium: View {
    let state: TodayState
    let now: Date

    var body: some View {
        if let rows {
            HStack(alignment: .top, spacing: Space.s4) {
                summary.frame(width: 118, alignment: .leading)
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                        if index > 0 { Spacer(minLength: Space.s1) }
                        row
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        } else {
            TodaySmall(state: state, now: now)
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetLabel(text: state.eyebrow(now: now), accent: true)
            Text(verbatim: state.title)
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(verbatim: state.detail)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .lineLimit(2)
            Spacer(minLength: Space.s1)
            // A later day has nothing to start yet, so it only says what's coming.
            switch state {
            case .running: WidgetCapsule(title: "Resume", systemImage: "play.fill")
            case .today: WidgetCapsule(title: "Start", systemImage: "play.fill")
            default: EmptyView()
            }
        }
        .frame(maxHeight: .infinity, alignment: .topLeading)
    }

    /// Three exercise lines for a planned workout, the next set for one running, else nil.
    private var rows: [ExerciseLine]? {
        switch state {
        case .today(let session), .later(let session):
            return session.exercises.prefix(3).map {
                ExerciseLine(id: $0.id, name: $0.name, detail: TodayState.line($0))
            }
        case .running(let running):
            guard let id = running.exerciseID, let name = running.exercise else { return nil }
            let detail = ["Next", running.setText?.lowercased(), running.figure].compactMap(\.self)
            return [ExerciseLine(id: id, name: name, detail: detail.joined(separator: " · "), current: true)]
        default:
            return nil
        }
    }
}
