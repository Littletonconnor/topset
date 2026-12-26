import Foundation
import Store
import Training

/// The words of a weekly cardio target, on Train and on its trail.
struct CardioTargetText: Equatable {
    /// "28 min to go", or "You made it".
    let title: String
    /// "62 of 90 min this week".
    let progress: String
    /// "62 of 90 min · 3 days left", or `progress` once there.
    let progressAndDays: String

    init(_ week: CardioTargetWeek, target: Int) {
        let toGo = CardioTarget.toGo(week.minutes, of: target)
        let done = String(localized: "\(week.minutes) of \(target) min")
        progress = String(localized: "\(done) this week")
        guard toGo > 0 else {
            title = String(localized: "You made it")
            progressAndDays = progress
            return
        }
        title = String(localized: "\(toGo) min to go")
        let days = week.daysLeft == 1 ? String(localized: "last day") : String(localized: "\(week.daysLeft) days left")
        progressAndDays = "\(done) · \(days)"
    }
}
