import Contracts
import Foundation
import Testing
import Training

@testable import Store

@Suite("Program from history")
struct ProgramFromHistoryTests {
    private let monday = Date(timeIntervalSince1970: 1_796_947_200)  // a Monday, 00:00 UTC

    private func session(_ day: Int, _ weekday: Weekday, _ lifts: [(String, Int, Int)]) -> ProgramFromHistory.Session {
        ProgramFromHistory.Session(
            date: monday.addingTimeInterval(Double(day) * 86_400), weekday: weekday,
            lifts: lifts.map { id, sets, reps in
                ProgramFromHistory.Lift(
                    exerciseID: id,
                    sets: Array(repeating: SetInput(type: .working, loadLb: 135, reps: reps, rpe: nil), count: sets))
            })
    }

    @Test("days repeated over 4 weeks become the program's days, on their weekdays, at the usual sets and reps")
    func twoDays() throws {
        var sessions: [ProgramFromHistory.Session] = []
        for week in 0..<4 {
            sessions.append(session(week * 7, .mon, [("back-squat", 3, 5), ("leg-curl", 3, 10)]))
            sessions.append(session(week * 7 + 3, .thu, [("bench-press", 4, 6), ("barbell-row", 3, 8)]))
        }
        let plan = try #require(ProgramFromHistory.build(sessions, goal: .strength, experience: .intermediate))
        #expect(plan.schedule == .setDays)
        #expect(plan.days.map(\.weekday) == [.mon, .thu])
        let squat = try #require(plan.days.first?.prescriptions.first)
        #expect(squat.exerciseID == "back-squat")
        #expect(squat.sets == 3)
        #expect(squat.reps == WireRange(min: 5, max: 7))
        #expect(squat.rpe == WireRange(min: 8, max: 8))
        #expect(plan.days.last?.prescriptions.map(\.exerciseID) == ["bench-press", "barbell-row"])
    }

    @Test("a lift done once in a day's four workouts stays out")
    func rareLift() throws {
        var sessions = (0..<4).map { session($0 * 7, .mon, [("back-squat", 3, 5), ("leg-curl", 3, 10)]) }
        sessions[0].lifts.append(ProgramFromHistory.Lift(exerciseID: "calf-raise", sets: []))
        sessions[1].lifts.append(
            ProgramFromHistory.Lift(
                exerciseID: "hip-thrust", sets: [SetInput(type: .working, loadLb: 135, reps: 10, rpe: nil)]))
        let plan = try #require(ProgramFromHistory.build(sessions, goal: .general, experience: .intermediate))
        #expect(plan.days.first?.prescriptions.map(\.exerciseID) == ["back-squat", "leg-curl"])
    }

    @Test("too few workouts make nothing; days on one weekday run on any days")
    func edges() throws {
        #expect(
            ProgramFromHistory.build([session(0, .mon, [("back-squat", 3, 5)])], goal: .general, experience: .new)
                == nil)
        let sessions = (0..<4).flatMap { week in
            [
                session(week * 7, .mon, [("back-squat", 3, 5)]),
                session(week * 7 + 7, .mon, [("bench-press", 3, 8)]),
            ]
        }
        let plan = try #require(ProgramFromHistory.build(sessions, goal: .general, experience: .new))
        #expect(plan.schedule == .anyDays)
        #expect(plan.days.allSatisfy { $0.weekday == nil })
        #expect(plan.deload == nil)
    }

    @Test("three workouts months apart make nothing, so the button stays hidden")
    func spreadOut() {
        let sessions = [0, 60, 120].map { session($0, .mon, [("back-squat", 3, 5)]) }
        #expect(ProgramFromHistory.build(sessions, goal: .general, experience: .intermediate) == nil)
    }

    @Test("forty workouts of six lifts build in well under the launch budget")
    func fast() {
        let lifts = (1...6).map { ("lift-\($0)", 4, 8) }
        let sessions = (0..<40).map { session($0, .mon, lifts) }
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            _ = ProgramFromHistory.build(sessions, goal: .general, experience: .intermediate)
        }
        // Runs off the main actor; generous for loaded CI runners, far under a cold launch.
        #expect(elapsed < .milliseconds(50))
    }
}
