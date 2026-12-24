import Contracts
import DesignSystem
import Foundation

/// One person's week as a bar of their own: a plate for each workout they
/// have done, on a bar as long as their own plan. Nothing on it is anyone else's.
struct PersonBar: Identifiable, Equatable {
    /// Their athlete id.
    let id: String
    let displayName: String
    let me: Bool
    let color: PlateColor
    let plates: [LoadedBar.Plate]
    /// Plates with a new best.
    let bests: Int
    /// How many workouts their plan holds this week; nil with no plan.
    let planned: Int?

    init(_ person: FriendRecord, plates: [WeekTogetherRecord.Plate], color: PlateColor) {
        id = person.athleteID
        displayName = person.displayName
        me = person.me
        self.color = color
        let own = plates.filter { $0.athleteID == person.athleteID }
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
}
