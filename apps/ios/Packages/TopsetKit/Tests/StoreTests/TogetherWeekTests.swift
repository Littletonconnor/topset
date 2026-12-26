import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("The week with friends on the same program")
struct TogetherWeekTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private var context: ModelContext { container.mainContext }

    private func partner(_ id: String, name: String, done: [String], sharesDays: Bool = true) -> ProgramPartnerRecord {
        let today = LocalDate.string(for: .now)
        return ProgramPartnerRecord(
            athleteID: id, displayName: name, week: 1, weeks: 8,
            days: ["a", "b"].map { .init(dayKey: $0, name: "Day \($0)", weekday: nil) }, sharesDays: sharesDays,
            done: done.map { .init(sessionID: "ses_\($0)", dayKey: $0, localDate: today, lifts: []) })
    }

    /// The lifter's program, with these friends on it as the last sync left them.
    private func run(with partners: [ProgramPartnerRecord], on programID: String? = nil) -> Program {
        let program = ProgramBook(context: context).start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let state = FriendsState(at: .now)
        context.insert(state)
        var tab = state.tab
        tab.together = ProgramTogetherRecord(programID: programID ?? program.id, partners: partners)
        state.apply(tab, at: .now)
        return program
    }

    @Test("a friend's workouts done come first, in their order, then the ones still to do")
    func places() throws {
        _ = run(with: [partner("ath_maya", name: "Maya Okafor", done: ["b"])])
        let week = try #require(TogetherWeek.read(in: context))
        let maya = try #require(week.friends.first)
        #expect(maya.name == "Maya" && maya.done == 1)
        #expect(maya.places.map(\.dayKey) == ["b", "a"])
        #expect(week.me.isMe && week.me.done == 0 && week.me.week == 1)
    }

    @Test("the lifter's own workout shows from the phone, before anything has synced")
    func ownFromThePhone() throws {
        let program = run(with: [partner("ath_maya", name: "Maya", done: [])])
        let day = try #require(program.current?.plan.days.first)
        DemoSeed.train(day, with: WorkoutLog(context: context), at: .now)
        let week = try #require(TogetherWeek.read(in: context))
        #expect(week.me.done == 1 && week.me.places.first?.dayKey == day.dayKey)
        let opened = try #require(TogetherDay.read(day.dayKey, in: week, context: context))
        #expect(opened.lifts.map(\.exerciseID) == day.prescriptions.map(\.exerciseID))
        #expect(opened.lifts.first?.figures["me"]?.set != nil)
    }

    @Test("friends on a program that isn't running, or none left, show nothing")
    func alone() {
        _ = run(with: [partner("ath_maya", name: "Maya", done: [])], on: "prg_other")
        #expect(TogetherWeek.read(in: context) == nil)
        #expect(TogetherWeek.friends([], places: [:]).isEmpty)
    }
}
