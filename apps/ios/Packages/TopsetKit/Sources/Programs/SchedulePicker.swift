import Contracts
import DesignSystem
import Store
import SwiftUI

/// Set days or any days, as one segmented choice: the program's days on their
/// weekdays, or in order on whichever days the lifter trains.
struct SchedulePicker: View {
    @Bindable var draft: PlanDraft

    var body: some View {
        Picker("When you train", selection: schedule) {
            Text("Set days").tag(PlanSchedule.setDays)
            Text("Any days").tag(PlanSchedule.anyDays)
        }
        .pickerStyle(.segmented)
        .cue(.selection, trigger: draft.plan.schedule)
    }

    private var schedule: Binding<PlanSchedule> {
        Binding(
            get: { draft.plan.schedule },
            set: { value in Motion.animate(.layout) { draft.setSchedule(value) } })
    }

    /// What any days means, under the choice.
    static func footer(days: Int) -> String {
        let times = days == 1 ? "once" : "\(days) times"
        return "Your days come up in order, on whichever days you train. The week is done once you’ve trained \(times)."
    }

    /// What set days means, under the weekday strip.
    static func setDaysFooter(days: Int) -> String {
        let count = days == 1 ? "1 day" : "\(days) days"
        return "\(count) a week, each on its weekday."
    }
}
