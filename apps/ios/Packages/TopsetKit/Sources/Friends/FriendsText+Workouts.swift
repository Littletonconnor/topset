import Contracts
import Foundation
import Store
import Training

/// What the Friends screens say about a friend's workouts.
extension FriendsText {
    /// "Push, yesterday"; the last day they trained when that workout is more than two weeks back or
    /// keeps its name; nil for someone with no workout in three months.
    static func newest(_ news: FriendNews, now: Date = .now, calendar: Calendar = .current) -> String? {
        if let workout = news.workout {
            return "\(FriendNews.title(workout)), \(when(workout.localDate, now: now, calendar: calendar))"
        }
        guard news.friend.week != nil else { return String(localized: "Keeps workouts private") }
        return news.friend.days.last.map {
            String(localized: "Last workout \(when($0, now: now, calendar: calendar))")
        }
    }

    /// "today", "yesterday", "Tuesday" within the week, then "Dec 3".
    ///
    /// - Parameter starting: it starts its line, so "Today".
    static func when(
        _ localDate: String, starting: Bool = false, now: Date = .now, calendar: Calendar = .current
    ) -> String {
        guard let date = LocalDate.date(from: localDate, calendar: calendar) else { return localDate }
        let today = calendar.startOfDay(for: now)
        let ago = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: today).day ?? 0
        // A friend further east can already be on tomorrow.
        switch ago {
        case ...0: return starting ? String(localized: "Today") : String(localized: "today")
        case 1: return starting ? String(localized: "Yesterday") : String(localized: "yesterday")
        case 2...6: return date.formatted(.dateTime.weekday(.wide))
        default: return date.formatted(.dateTime.month(.abbreviated).day())
        }
    }

    /// "42 workouts".
    static func workouts(_ count: Int) -> String {
        count == 1 ? String(localized: "1 workout") : String(localized: "\(count) workouts")
    }

    /// "Riley · yesterday · 52 min".
    static func details(_ workout: FriendWorkoutRecord, now: Date = .now, calendar: Calendar = .current) -> String {
        [
            firstName(workout.displayName), when(workout.localDate, now: now, calendar: calendar),
            workout.minutes.map { minutes($0) },
        ].compactMap { $0 }.joined(separator: " · ")
    }

    /// "205 lb × 5 @ 8".
    static func topSet(_ set: FriendLiftRecord.TopSet, unit: WeightUnit = .current, effort: EffortScale = .current)
        -> String
    {
        "\(loadLabel(set.loadLb, unit: unit)) × \(set.reps)\(set.rpe.map { effort.after(Double($0)) } ?? "")"
    }
}
