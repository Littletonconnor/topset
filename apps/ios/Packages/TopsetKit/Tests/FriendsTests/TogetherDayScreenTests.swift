import Testing

@testable import Friends
@testable import Store

@MainActor
@Suite("A workout beside a friend's")
struct TogetherDayScreenTests {
    @Test("a lift is read out by person, and a private weight as done")
    func spoken() {
        let person = { (name: String?) in
            TogetherWeek.Person(
                id: name ?? "me", name: name, place: 0, week: 1, weeks: 8, startsOn: nil, sharesDays: true, places: [])
        }
        let sides = [person(nil), person("Maya"), person("Jo")].map {
            TogetherDay.Side(person: $0, doneOn: nil, keepsLifts: false)
        }
        let lift = TogetherDay.Lift(
            exerciseID: "barbell-bench-press",
            figures: ["me": .init(set: "185 × 5 @ 8", isBest: true), "Maya": .init(set: nil, isBest: false)])
        #expect(TogetherDayScreen.spoken(lift, sides: sides) == "You: 185 × 5 @ 8, new best. Maya: done")
    }
}
