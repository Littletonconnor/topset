import Contracts

/// Your week's answers before they save.
struct YourWeekForm: Equatable {
    static let minuteChoices = [45, 60, 75, 90]

    var days: [Weekday]
    var minutes: Int?
    var limit = ""

    init(days: [Weekday], minutes: Int?) {
        self.days = days
        self.minutes = minutes
    }

    /// "4 days a week. You can still train on any day."
    var daysText: String {
        switch days.count {
        case 0: "Pick the days you plan to train. You can still train on any day."
        case 1: "1 day a week. You can still train on any day."
        default: "\(days.count) days a week. You can still train on any day."
        }
    }
}
