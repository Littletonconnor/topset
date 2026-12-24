import Contracts
import Testing
import Training

@testable import Store

@Suite("Why it fits you")
struct ReadyProgramReasonsTests {
    let input = ReadyProgram.Input(experience: .intermediate, weekdays: [.mon, .tue, .thu, .fri], gymName: "Home")

    @Test("the sets claim holds only while the plan still has them")
    func volume() throws {
        let ready = try #require(ReadyProgram.make(.muscle, for: input))
        #expect(ready.reasons(for: ready.plan, input: input).first?.title == "10 or more hard sets a week")
        var cut = ready.plan
        for day in cut.days.indices { cut.days[day].prescriptions.removeLast(3) }
        #expect(!ready.reasons(for: cut, input: input).contains { $0.title.contains("hard sets") })
    }

    @Test("the gym is named only when it can load every lift")
    func gym() throws {
        let ready = try #require(ReadyProgram.make(.muscle, for: input))
        #expect(ready.reasons(for: ready.plan, input: input).last?.title == "Every lift is in your gym")
        var bare = input
        bare.kit = []
        #expect(ready.reasons(for: ready.plan, input: bare).last?.title != "Every lift is in your gym")
    }

    @Test("fewer workouts than training days says why")
    func fewerDays() throws {
        let ready = try #require(ReadyProgram.make(.lessTime, for: input))
        #expect(ready.reasons(for: ready.plan, input: input).contains { $0.title == "2 days covers it" })
    }

    @Test("two days say what waits, unless the lifter asked to bring it up")
    func later() throws {
        let ready = try #require(ReadyProgram.make(.lessTime, for: input))
        #expect(ready.reasons(for: ready.plan, input: input).contains { $0.title == "Big muscles first" })
        var focused = input
        focused.focus = [.rearDelts]
        #expect(!ready.reasons(for: ready.plan, input: focused).contains { $0.title == "Big muscles first" })
    }

    @Test("the line under the name")
    func line() throws {
        let ready = try #require(ReadyProgram.make(.muscle, for: input))
        #expect(ReadyProgram.line(ready.plan) == "4 days a week · 6 weeks")
    }
}
