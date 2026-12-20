import Foundation
import Store
import Testing
import Training

@testable import Contracts
@testable import Friends

@Suite("Month recap text")
struct MonthRecapTextTests {
    private let november = DateComponents(calendar: .iso, year: 2026, month: 11, day: 1).date ?? .now

    private func recap(days: Int, before: Int, bests: Int = 0, lifts: [MonthRecap.Lift] = []) -> MonthRecap {
        MonthRecap(
            month: november, days: days, daysBefore: before, workouts: 14, sets: 212, newBests: bests, lifts: lifts)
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

    @Test("the month's days read against the month before, and its figures in one line")
    func summary() {
        #expect(MonthRecapText.versus(recap(days: 12, before: 9)) == "3 more than October")
        #expect(MonthRecapText.versus(recap(days: 7, before: 9)) == "2 fewer than October")
        #expect(MonthRecapText.versus(recap(days: 9, before: 9)) == "Same as October")
        #expect(MonthRecapText.versus(recap(days: 9, before: 0)) == nil)
        #expect(MonthRecapText.figures(recap(days: 12, before: 9, bests: 3)) == "14 workouts · 212 sets · 3 new bests")
        #expect(MonthRecapText.key(november) == "2026-11")
    }

    @Test("a lift that moved shows both est. maxes in the lifter's unit")
    func moved() {
        let lift = MonthRecap.Lift(exerciseID: "back-squat", name: "Back Squat", fromLb: 225, toLb: 235, percent: 4)
        #expect(MonthRecapText.moved(lift, unit: .pounds) == "Est. max 225 → 235 lb")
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
        #expect(MonthRecapText.winners(.consistent, in: month) == "Ben")
        #expect(MonthRecapText.winners(.strength, in: month) == "You and Ben")
        #expect(MonthRecapText.winners(.bests, in: month) == nil)
        #expect(MonthRecapText.winningFigure(.consistent, in: month) == "12 of 12 days")
        #expect(MonthRecapText.winningFigure(.strength, in: month) == "+2.5% est. max")
    }

    @Test("a friend's row leaves out what they keep private")
    func row() {
        #expect(
            MonthRecapText.row(
                person("Ben") {
                    $0.days = 10
                    $0.planned = 12
                    $0.strengthPct = 2.1
                    $0.newBests = 3
                })
                == "10 of 12 days · +2.1% · 3 new bests")
        #expect(
            MonthRecapText.row(
                person("Ben") {
                    $0.days = 4
                    $0.newBests = 0
                }) == "4 days")
        #expect(
            MonthRecapText.row(person("Ben") { _ in })
                == "Keeps their month private")
        #expect(MonthRecapText.percent(12.4) == "12%")
    }
}
