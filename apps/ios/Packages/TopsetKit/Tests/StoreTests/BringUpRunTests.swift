import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@Suite("Six weeks on one muscle")
struct BringUpTradeTests {
    static func lifter(_ experience: Experience = .intermediate) -> ReadyProgram.Input {
        ReadyProgram.Input(experience: experience, weekdays: [.mon, .tue, .thu, .fri])
    }

    static func upperLower() throws -> ProgramSpec {
        try #require(ReadyProgram.make(.muscle, for: lifter())).plan
    }

    @Test("in every ready-made program, each muscle that comes up gains sets and no other leaves its range")
    func everyProgram() throws {
        for program in ReadyProgram.all {
            let plan = try #require(ReadyProgram.make(program, for: Self.lifter())).plan
            for muscle in BringUpTrade.choices {
                guard let trade = BringUpTrade([muscle], now: plan, even: plan, for: Self.lifter()) else { continue }
                let note = "\(program.name), \(muscle.name)"
                let gain = try #require(trade.gains.first)
                #expect(gain.to > gain.from && gain.to <= gain.from + 7, "\(note): \(gain.from) to \(gain.to)")
                for hold in trade.holds {
                    let floor = min(hold.from, PlanVolume.range(for: hold.group).lowerBound)
                    #expect(hold.to >= hold.from * 0.5, "\(note): \(hold)")
                    // A helper set given up on another muscle's lift may take the arms or shoulders just under theirs.
                    let slack: Double = [.arms, .shoulders, .glutes].contains(hold.group) ? hold.from * 0.5 : 0
                    #expect(hold.to >= floor - slack, "\(note): \(hold)")
                }
                #expect(trade.minutes <= 12, "\(note): \(trade.minutes) min longer")
                #expect(trade.after.focus.count == 1)
            }
        }
    }

    @Test("side delts gain sets and open the workouts that train them")
    func sideDelts() throws {
        let plan = try Self.upperLower()
        let trade = try #require(BringUpTrade([.sideDelts], now: plan, even: plan, for: Self.lifter()))
        for day in trade.after.days {
            let own = day.prescriptions.map { BlockChoices.Focus.sideDelts.isTrained(by: $0.exerciseID) }
            #expect(own == own.sorted { $0 && !$1 }, "\(day.name)")
        }
        #expect(BringUpText.title(trade.muscles) == "Side delts come up")
        #expect(BringUpText.title([.chest]) == "Chest comes up")
    }

    @Test("a muscle already at the most that helps has nothing to gain")
    func full() throws {
        var plan = try Self.upperLower()
        plan.days = plan.days.map { day in
            var day = day
            day.prescriptions = [
                Prescription(
                    slotKey: "\(day.dayKey).0", exerciseID: "pec-deck", sets: 5, reps: WireRange(min: 10, max: 15),
                    target: .rpe)
            ]
            return day
        }
        #expect(BringUpTrade([.chest], now: plan, even: plan, for: Self.lifter()) == nil)
    }
}

extension ProgramBookTests {
    private func running(_ defaults: UserDefaults) throws -> (program: Program, trade: BringUpTrade, run: BringUpRun) {
        let plan = try BringUpTradeTests.upperLower()
        let program = book.start(plan, startOn: Self.day(-14), at: Self.day(-14))
        let now = try #require(program.current?.plan)
        let trade = try #require(
            BringUpTrade([.sideDelts], now: now, even: now, for: BringUpTradeTests.lifter()))
        let start = GoalSet(loadLb: 20, reps: 12)
        let id = try #require(
            trade.after.days.flatMap(\.prescriptions).first {
                BlockChoices.Focus.sideDelts.isTrained(by: $0.exerciseID)
            }?.exerciseID)
        let starts = [id: start, "back-squat": GoalSet(loadLb: 225, reps: 5)]
        book.start(
            BringUpRun(trade, programID: program.id, startedAt: Self.day(0), starts: starts), in: program,
            defaults: defaults)
        return (program, trade, try #require(BringUpRun.current(for: program, defaults: defaults)))
    }

    @Test("it changes the program at once, counts six weeks, and going back to even restores every set")
    func bringUpAndBack() throws {
        let defaults = try freshDefaults()
        let (program, trade, run) = try running(defaults)
        #expect(program.current?.plan.days == trade.after.days)
        #expect(run.week(at: Self.day(0)) == 1 && run.week(at: Self.day(8)) == 2)
        #expect(!run.isDone(at: Self.day(41)) && run.isDone(at: Self.day(42)))
        #expect(BringUpText.progress(run, at: Self.day(8)) == "Side delts, week 2 of 6")
        #expect(BringUpText.progress(run, at: Self.day(42)) == "Side delts, 6 weeks on")

        book.backToEven(run, in: program, defaults: defaults, at: Self.day(42))
        let even = try #require(program.current?.plan)
        #expect(even.focus == trade.before.focus)
        for (day, old) in zip(even.days, trade.before.days) {
            for slot in old.prescriptions where !BlockChoices.Focus.sideDelts.isTrained(by: slot.exerciseID) {
                #expect(day.prescriptions.first { $0.slotKey == slot.slotKey }?.sets == slot.sets)
            }
        }
        let gain = try #require(trade.gains.first)
        #expect(gain.muscle.sets(in: even.days) >= min(gain.from, (gain.to * 0.5).rounded()))
        #expect(BringUpRun.current(for: program, defaults: defaults) == nil)
    }

    @Test("sets the lifter changed since stay as they left them")
    func bringUpKeepsEdits() throws {
        let (_, trade, run) = try running(try freshDefaults())
        var plan = trade.after
        let slot = try #require(plan.days[0].prescriptions.last)
        try plan.apply(.updatePrescription(slotKey: slot.slotKey, set: PrescriptionPatch(sets: 1)))
        #expect(run.even(plan).prescription(slot.slotKey)?.sets == 1)
    }

    @Test("undoing the change ends it, and a program that starts again takes it along")
    func bringUpFollows() throws {
        let defaults = try freshDefaults()
        let (program, trade, _) = try running(defaults)
        BringUpRun.follow(from: program.id, to: "next", defaults: defaults)
        #expect(BringUpRun.current(for: program, defaults: defaults) == nil)
        BringUpRun.follow(from: "next", to: program.id, defaults: defaults)
        #expect(BringUpRun.current(for: program, defaults: defaults) != nil)
        book.save(trade.before, to: program, at: Self.day(1))
        #expect(BringUpRun.current(for: program, defaults: defaults) == nil)
    }

    @Test("the end shows the muscle's own lift, and names a lift that slipped")
    func bringUpResult() throws {
        let (_, _, run) = try running(try freshDefaults())
        let raise = try #require(run.starts.keys.first { $0 != "back-squat" })
        var now = [raise: GoalSet(loadLb: 25, reps: 14), "back-squat": GoalSet(loadLb: 225, reps: 6)]
        let held = BringUpResult(run, now: now)
        #expect(held.lifts.map(\.exerciseID) == [raise])
        #expect(held.lifts.first.map(BringUpText.change) == "20 × 12 → 25 × 14")
        #expect(BringUpText.others(held) == "Every other lift held or went up.")
        now["back-squat"] = GoalSet(loadLb: 205, reps: 5)
        #expect(BringUpResult(run, now: now).slipped == ["back-squat"])
    }
}
