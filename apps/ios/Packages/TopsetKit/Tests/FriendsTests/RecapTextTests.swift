import Foundation
import Store
import Testing
import Training

@testable import Contracts
@testable import Friends

@Suite("Recap text")
struct RecapTextTests {
    private let november = DateComponents(calendar: .iso, year: 2026, month: 11, day: 1).date ?? .now

    private func recap(days: Int, before: Int, bests: Int = 0, lifts: [TrainingRecap.Lift] = []) -> TrainingRecap {
        TrainingRecap(
            period: .month(november), days: days, daysBefore: before,
            parts: [.init(start: november, days: 1), .init(start: november.addingTimeInterval(86_400), days: 3)],
            workouts: 14, newBests: bests, lifts: lifts)
    }

    private func person(_ name: String, me: Bool = false, _ set: (inout FriendsMonthRecord.Person) -> Void)
        -> FriendsMonthRecord.Person
    {
        var person = FriendsMonthRecord.Person(
            athleteID: "ath_\(name)", displayName: name, me: me, days: nil, planned: nil, strengthPct: nil,
            newBests: nil)
        set(&person)
        return person
    }

    @Test("the month's days read against the month before, and its new bests in one line")
    func summary() {
        #expect(RecapText.versus(recap(days: 12, before: 9)) == "3 more than October")
        #expect(RecapText.versus(recap(days: 7, before: 9)) == "2 fewer than October")
        #expect(RecapText.versus(recap(days: 9, before: 9)) == "Same as October")
        #expect(RecapText.versus(recap(days: 9, before: 0)) == nil)
        #expect(RecapText.title(recap(days: 12, before: 9)) == "12 days trained")
        #expect(RecapText.detail(recap(days: 12, before: 9, bests: 3)) == "3 more than October, 3 new bests")
        #expect(RecapText.detail(recap(days: 1, before: 0, bests: 1)) == "1 new best")
        #expect(RecapText.detail(recap(days: 1, before: 0)) == nil)
    }

    @Test("a year names itself and the year before")
    func year() {
        let start = DateComponents(calendar: .iso, year: 2026, month: 1, day: 1).date ?? .now
        let recap = TrainingRecap(
            period: .year(start), days: 137, daysBefore: 116, parts: [.init(start: start, days: 11)], workouts: 141,
            newBests: 0, lifts: [])
        #expect(RecapText.name(recap.period) == "2026")
        #expect(RecapText.versus(recap) == "21 more than 2025")
        #expect(RecapText.detail(recap) == "21 more than 2025")
    }

    @Test("a lift that moved says what is between the two est. maxes it shows")
    func moved() {
        let lift = TrainingRecap.Lift(
            exerciseID: "back-squat", name: "Back Squat", fromLb: 224.6, toLb: 235.4, percent: 4)
        let moved = RecapText.moved(lift, unit: .pounds)
        #expect(moved.gained == "10 lb")
        #expect(moved.from == "from 225")
        #expect(moved.now == "235 lb")
    }

    @Test("awards name every winner, the reader as You, with the figure that won")
    func awards() {
        let month = FriendsMonthRecord(
            month: "2026-11",
            people: [
                person("Ana Ruiz", me: true) {
                    $0.days = 12
                    $0.planned = 12
                    $0.strengthPct = 2.5
                    $0.topLift = .init(exerciseID: "back-squat", gainLb: 14.2)
                    $0.newBests = 3
                },
                person("Ben Cho") {
                    $0.days = 12
                    $0.planned = 12
                    $0.strengthPct = 2.5
                    $0.newBests = 1
                },
            ],
            awards: [
                .init(kind: .consistent, athleteID: "ath_Ben Cho"),
                .init(kind: .strength, athleteID: "ath_Ana Ruiz"), .init(kind: .strength, athleteID: "ath_Ben Cho"),
            ])
        #expect(RecapText.winners(.consistent, in: month) == "Ben")
        #expect(RecapText.winners(.strength, in: month) == "You and Ben")
        #expect(RecapText.winners(.bests, in: month) == nil)
        #expect(RecapText.won(.strength, in: month).map(\.displayName) == ["Ana Ruiz", "Ben Cho"])
        #expect(RecapText.winningFigure(.consistent, in: month) == "12 of 12 days")
        #expect(RecapText.winningFigure(.strength, in: month) == "Back Squat +14 lb")
    }

    @Test("a friend's row leaves out what they keep private")
    func row() {
        #expect(
            RecapText.row(
                person("Ben") {
                    $0.days = 10
                    $0.planned = 12
                    $0.strengthPct = 2.1
                    $0.topLift = .init(exerciseID: "back-squat", gainLb: 9)
                    $0.newBests = 3
                })
                == "10 of 12 days · Back Squat +9 lb · 3 new bests")
        // Weights private: a word, never a percent.
        #expect(RecapText.row(person("Ben") { $0.strengthPct = 2.1 }) == "Stronger")
        #expect(RecapText.row(person("Ben") { _ in }) == "Keeps their month private")
        #expect(
            RecapText.row(
                person("Ben") {
                    $0.days = 4
                    $0.newBests = 0
                }) == "4 days")
        // No plan and nothing logged: a bare "0 days" reads as if a number went missing.
        #expect(RecapText.row(person("Ben") { $0.days = 0 }) == "No workouts")
        #expect(
            RecapText.row(person("Ben") { _ in })
                == "Keeps their month private")
    }
}
