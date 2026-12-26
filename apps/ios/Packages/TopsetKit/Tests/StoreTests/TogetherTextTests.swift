import Contracts
import Foundation
import Testing

@testable import Store

@Suite("How the week with friends reads")
struct TogetherTextTests {
    /// Saturday 26 December 2026, noon.
    private let now = LocalDate.date(from: "2026-12-26")?.addingTimeInterval(12 * 3600) ?? .now

    /// - Parameter week: 0 stands for a first day still ahead, on Monday; nil for a finished program.
    private func person(
        _ name: String?, done: Int, week: Int? = 3, sharesDays: Bool = true
    ) -> TogetherWeek.Person {
        .init(
            id: name ?? "me", name: name, place: 1, week: week == 0 ? nil : week, weeks: 8,
            startsOn: week == 0 ? "2026-12-28" : nil, sharesDays: sharesDays,
            places: (0..<4).map {
                .init(dayKey: "\($0)", name: "Day \($0)", doneOn: $0 < done ? "2026-12-2\($0 + 2)" : nil)
            })
    }

    private func week(_ me: Int, _ friends: [TogetherWeek.Person]) -> TogetherWeek {
        TogetherWeek(
            programID: "prg_1", programName: "Strength and Size", me: person(nil, done: me), friends: friends, next: nil
        )
    }

    private func title(_ me: Int, _ friends: [TogetherWeek.Person]) -> String {
        TogetherText.title(week(me, friends), now: now)
    }

    @Test("with one friend it says who is ahead and by how many")
    func one() {
        #expect(title(2, [person("Maya", done: 3)]) == "Maya is one ahead")
        #expect(title(3, [person("Maya", done: 1)]) == "You’re two ahead")
        #expect(title(2, [person("Maya", done: 2)]) == "You’re level with Maya")
        #expect(title(4, [person("Maya", done: 4)]) == "You both did all four")
    }

    @Test("with several it names whoever leads")
    func several() {
        let jo = person("Jo", done: 1)
        #expect(title(2, [person("Maya", done: 3), jo]) == "Maya is one ahead")
        #expect(title(2, [person("Maya", done: 3), person("Jo", done: 3)]) == "Maya and Jo are one ahead")
        #expect(title(3, [person("Maya", done: 3), jo]) == "You’re level with Maya")
        #expect(title(1, [person("Maya", done: 1), jo]) == "You’re all level")
        #expect(title(4, [person("Maya", done: 4), person("Jo", done: 4)]) == "You all did all four")
    }

    @Test("someone not started, finished or keeping their days private is never behind")
    func besides() {
        let starts = person("Maya", done: 0, week: 0)
        #expect(title(2, [starts]) == "Maya starts Monday")
        #expect(title(2, [person("Maya", done: 0, week: nil)]) == "Maya finished the program")
        #expect(title(2, [person("Maya", done: 0, sharesDays: false)]) == "You’re training with Maya")
        #expect(title(2, [starts, person("Jo", done: 1)]) == "You’re one ahead")
        #expect(TogetherText.week(of: starts, now: now) == "Starts Monday")
    }

    @Test("the last workout a friend did is under it, with whose it was when there are several")
    func detail() {
        let maya = person("Maya", done: 4)
        #expect(TogetherText.detail(week(1, [maya]), now: now) == "Day 3, yesterday")
        #expect(TogetherText.detail(week(1, [maya, person("Jo", done: 0)]), now: now) == "Maya: Day 3, yesterday")
        #expect(
            TogetherText.detail(week(1, [person("Jo", done: 0)]), now: now) == "No workouts from Jo yet this week")
    }

    @Test(
        "the next workout says its day, with on before a weekday",
        arguments: [(0.0, "today"), (1, "tomorrow"), (2, "on Monday")])
    func next(days: Double, says: String) {
        let day = ProgramDay(dayKey: "a", name: "Heavy Upper", weekday: nil, prescriptions: [])
        let next = TogetherWeek.Next(day: day, date: now.addingTimeInterval(days * 86_400), isThisWeek: false)
        #expect(TogetherText.next(next, now: now) == "Next is Heavy Upper, \(says)")
    }

    @Test("the week is named once while everyone is in the same one")
    func weeks() {
        #expect(TogetherText.program(week(1, [person("Maya", done: 1)])) == "Strength and Size · Week 3 of 8")
        #expect(TogetherText.program(week(1, [person("Maya", done: 1, week: 1)])) == "Strength and Size")
    }
}
