import Activities
import DesignSystem
import SwiftUI
import WidgetKit

/// Next workout, small: the workout and one line under it in the sky, and
/// the lifter doing the lift that comes first or next.
struct TodaySmall: View {
    let state: TodayState
    let now: Date

    var body: some View {
        SceneWidget(exerciseID: state.liftID, date: now) { ink, quiet in
            TodayWords(state: state, now: now, ink: ink, quiet: quiet, isShort: true)
        }
    }
}

/// The word or two, the workout and its line that every Home Screen size
/// opens with. A workout running adds the set it is on, or on the small size
/// says it in place of the line.
struct TodayWords: View {
    let state: TodayState
    let now: Date
    let ink: Color
    let quiet: Color
    /// Three lines, all there is sky for on the small size.
    var isShort = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: state.eyebrow(now: now)).font(.topsetFootnote.weight(.semibold)).foregroundStyle(quiet)
            Text(verbatim: state.title)
                .font(.topsetTitle2)
                .foregroundStyle(ink)
                .minimumScaleFactor(0.7)
                .widgetAccentable()
            if !isShort || state.nextSet == nil {
                Text(verbatim: state.detail).font(.topsetFootnote).foregroundStyle(quiet)
            }
            if let set = state.nextSet {
                Text(verbatim: set).font(.topsetFootnote.weight(.semibold)).foregroundStyle(ink)
            }
        }
        .lineLimit(1)
    }
}
