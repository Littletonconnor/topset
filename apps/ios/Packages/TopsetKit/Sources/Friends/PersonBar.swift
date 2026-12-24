import Contracts
import DesignSystem
import Foundation
import Store

/// One person's week as a bar of their own: a plate for each workout they
/// have done, on a bar as long as their own plan. Nothing on it is anyone else's.
struct PersonBar: Identifiable, Equatable {
    /// Their athlete id.
    let id: String
    let displayName: String
    let me: Bool
    let color: PlateColor
    /// The day of each plate, oldest first.
    let dates: [String]
    let plates: [LoadedBar.Plate]
    /// Plates with a new best.
    let bests: Int
    /// How many workouts their plan holds this week; nil with no plan.
    let planned: Int?
    /// What the lifter called their newest workout; nil for a friend, whose row has the workout itself.
    let lastName: String?

    /// - Parameter names: what each day's workout was called, by its date.
    init(
        _ person: FriendRecord, plates: [WeekTogetherRecord.Plate], color: PlateColor, names: [String: String] = [:]
    ) {
        id = person.athleteID
        displayName = person.displayName
        me = person.me
        self.color = color
        let own = plates.filter { $0.athleteID == person.athleteID }
        dates = own.map(\.localDate)
        lastName = own.last.flatMap { names[$0.localDate] }
        let letters = FriendsText.firstName(person.displayName)
        self.plates = own.map { LoadedBar.Plate(color: color, name: letters, gold: $0.newBest) }
        bests = own.count(where: \.newBest)
        planned = person.week?.planned.flatMap { $0 > 0 ? $0 : nil }
    }

    var done: Int { plates.count }
    /// "You", or their first name.
    var name: String { me ? String(localized: "You") : FriendsText.firstName(displayName) }
    /// Room on the bar: their plan, or always one more than is on it.
    var room: Int { WeekLoadBar.room(done: done, planned: planned) }
    /// Every workout they planned is done.
    var isFull: Bool { planned.map { done >= $0 } ?? false }

    /// "2 of 4", or "2 workouts" with no plan.
    var count: String {
        if let planned { return String(localized: "\(done) of \(planned)") }
        return done == 1 ? String(localized: "1 workout") : String(localized: "\(done) workouts")
    }

    /// "2 of 4 workouts", or "2 workouts" with no plan.
    var countOfWorkouts: String { planned == nil ? count : String(localized: "\(count) workouts") }

    /// "Upper · Yesterday", the newest plate; nil on an empty bar.
    func lastLine(now: Date = .now) -> String? {
        guard let date = dates.last else { return nil }
        let day = FriendsText.day(date, now: now)
        return lastName.map { "\($0) · \(day)" } ?? day
    }

    /// "Your week" or "Riley’s week".
    var title: String { me ? String(localized: "Your week") : String(localized: "\(name)’s week") }

    /// "2 to go by Sunday"; nil once the bar is full, or with no plan.
    var left: String? {
        guard let planned, done < planned else { return nil }
        return String(localized: "\(planned - done) to go by Sunday")
    }
}

/// A day on someone's bar: what they did, and their workout where they share it.
struct PersonDay: Identifiable, Equatable {
    /// "2026-12-22".
    let date: String
    let name: String
    let workout: FriendWorkoutRecord?

    var id: String { date }
    /// "Bench Press 205 × 6" when the workout had a new best.
    var best: String? { workout?.lifts.first(where: \.newBest).map { FriendNews.best($0) } }

    /// Each day they lifted this week, oldest first. Workouts past the plan
    /// are listed too, though the bar has no more room for them.
    static func all(_ bar: PersonBar, tab: FriendsTabRecord, own: OwnWeek, monday: String) -> [PersonDay] {
        let shared = (bar.me ? tab.mine ?? [] : tab.latest).filter {
            $0.athleteID == bar.id && $0.metres == nil && $0.localDate >= monday
        }
        let phone = bar.me ? own.names : [:]
        let dates = Set(bar.dates).union(shared.map(\.localDate)).union(phone.keys)
        return dates.sorted().map { date in
            let workout = shared.first { $0.localDate == date }
            return PersonDay(
                date: date, name: phone[date] ?? workout?.name ?? String(localized: "Workout"), workout: workout)
        }
    }
}
