import Contracts
import DesignSystem
import Store
import SwiftUI

/// Set days or any days, as one segmented choice: the program's days on their
/// weekdays, or in order on whichever days the lifter trains.
struct SchedulePicker: View {
    let schedule: PlanSchedule
    let onChange: (PlanSchedule) -> Void

    init(schedule: PlanSchedule, onChange: @escaping (PlanSchedule) -> Void) {
        self.schedule = schedule
        self.onChange = onChange
    }

    init(draft: PlanDraft) {
        self.init(schedule: draft.plan.schedule) { draft.setSchedule($0) }
    }

    var body: some View {
        Picker("When you train", selection: choice) {
            Text("Set days").tag(PlanSchedule.setDays)
            Text("Any days").tag(PlanSchedule.anyDays)
        }
        .pickerStyle(.segmented)
        .cue(.selection, trigger: schedule)
    }

    private var choice: Binding<PlanSchedule> {
        Binding(
            get: { schedule },
            set: { value in Motion.animate(.layout) { onChange(value) } })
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
