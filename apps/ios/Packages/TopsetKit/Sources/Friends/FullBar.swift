import Contracts
import DesignSystem
import Foundation
import Store

/// A week when everyone's planned workouts are done: what the full bar's page
/// says. The bar empties on Monday, and this goes with it.
struct FullBar: Equatable, Identifiable {
    /// The week's Monday, "2026-12-21".
    let id: String
    let week: FriendsWeek
    /// "Dec 21 – 27".
    let dates: String
    /// Who put the last plate on, and their workout: "Lower, Today".
    let last: Person?
    /// Who walked and ran furthest, and how far.
    let furthest: Person?

    struct Person: Equatable {
        let id: String
        let name: String
        let line: String
        let detail: String
    }

    /// Nil until every planned workout is on the bar.
    init?(_ week: FriendsWeek, tab: FriendsTabRecord, monday: String, now: Date = .now) {
        guard week.planned > 0, week.done >= week.planned else { return nil }
        id = monday
        self.week = week
        dates =
            LocalDate.date(from: monday).flatMap { start in
                Calendar.current.date(byAdding: .day, value: 6, to: start).map { end in
                    (start..<end).formatted(.interval.month(.abbreviated).day())
                }
            } ?? ""
        let people = Dictionary(tab.people.map { ($0.athleteID, $0) }) { first, _ in first }
        last = week.lastPlate.flatMap { plate in
            people[plate.athleteID].map { person in
                let workout = (tab.latest + (tab.mine ?? [])).first {
                    $0.athleteID == plate.athleteID && $0.localDate == plate.localDate && $0.metres == nil
                }
                let day = FriendsText.day(plate.localDate, now: now)
                return Person(
                    id: person.athleteID, name: person.displayName,
                    line: person.me
                        ? String(localized: "You put the last plate on")
                        : String(localized: "\(FriendsText.firstName(person.displayName)) put the last plate on"),
                    detail: workout.map { "\($0.name), \(day)" } ?? day)
            }
        }
        furthest = week.walkers.filter { $0.metres > 0 }.max { $0.metres < $1.metres }.flatMap { walker in
            people[walker.id].map { person in
                Person(
                    id: person.athleteID, name: person.displayName,
                    line: person.me
                        ? String(localized: "You went furthest")
                        : String(localized: "\(FriendsText.firstName(person.displayName)) went furthest"),
                    detail: FriendsText.distance(walker.metres))
            }
        }
    }
}
