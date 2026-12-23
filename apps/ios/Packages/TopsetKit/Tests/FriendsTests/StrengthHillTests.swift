import DesignSystem
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("Friends on a lift's hill")
struct StrengthHillTests {
    @Test("someone with no level yet isn't on the hill, and everyone else is on theirs")
    func standers() {
        let people = [
            StrengthHill.Person(id: "me", name: "Sam", me: true, level: "intermediate"),
            StrengthHill.Person(id: "ana", name: "Ana", level: nil),
            StrengthHill.Person(id: "jo", name: "Jo", level: "elite"),
        ]
        #expect(StrengthHill.standers(people) == [.init(id: "me", level: 2), .init(id: "jo", level: 4)])
        #expect(StrengthHill.levels.first == "Beginner")
    }

    @Test("the lifter stands in front of friends on the same level")
    func front() {
        let rows = [
            StrengthRowRecord(athleteID: "ana", displayName: "Ana", me: false, level: "novice", gainPct: nil),
            StrengthRowRecord(athleteID: "me", displayName: "Sam", me: true, level: "novice", gainPct: 4),
        ]
        let people = FriendsStrengthSection.people(rows, colors: ["ana": .red])
        #expect(people.map(\.id) == ["me", "ana"])
        #expect(people.last?.color == .red)
    }
}
