import Testing

@testable import Training

@Suite("Usual start")
struct UsualStartTests {
    /// Starts at these clock times, newest first.
    private func starts(_ times: [(Int, Int)], isWeekend: Bool = false) -> [UsualStart.Start] {
        times.enumerated().map { index, time in
            .init(minutes: time.0 * 60 + time.1, isWeekend: isWeekend, day: "2026-12-\(20 - index)")
        }
    }

    @Test("the middle of the last six, to the quarter hour, so one late night doesn't move it")
    func middle() throws {
        let usual = try #require(UsualStart(starts([(17, 58), (18, 5), (21, 0), (17, 55), (18, 2), (18, 10)])))
        #expect(usual.weekday == 18 * 60)
        #expect(UsualStart.reminder(for: usual.weekday) == 17 * 60 + 30)
        #expect(UsualStart(starts([(18, 0), (18, 0)])) == nil)
    }

    @Test("older workouts than the last six don't count")
    func recent() throws {
        let now = [(Int, Int)](repeating: (7, 0), count: 6)
        let before = [(Int, Int)](repeating: (18, 0), count: 6)
        let usual = try #require(UsualStart(starts(now + before)))
        #expect(usual.weekday == 7 * 60)
        #expect(usual.shown.count == 6)
        #expect(usual.isSteady)
    }

    @Test("weekends have their own time once there are three of them")
    func weekends() throws {
        let evenings = starts([(18, 0), (18, 0), (18, 0)])
        let two = try #require(UsualStart(starts([(9, 0), (9, 0)], isWeekend: true) + evenings))
        #expect(two.weekend == 18 * 60)
        let three = try #require(UsualStart(starts([(9, 0), (9, 0), (9, 0)], isWeekend: true) + evenings))
        #expect(three.weekend == 9 * 60)
        #expect(three.weekday == 18 * 60)
        #expect(three.isSteady)
    }

    @Test("it moves only when the usual start is half an hour away from before")
    func moves() throws {
        let before = (weekday: 18 * 60, weekend: 18 * 60)
        let near = try #require(UsualStart(starts([(18, 20), (18, 16), (18, 18)]), before: before))
        #expect(near.weekday == 18 * 60)
        let far = try #require(UsualStart(starts([(18, 30), (18, 30), (18, 30)]), before: before))
        #expect(far.weekday == 18 * 60 + 30)
    }

    @Test("starts more than three hours apart aren't steady")
    func unsteady() {
        #expect(UsualStart(starts([(7, 0), (12, 0), (18, 0)]))?.isSteady == false)
        #expect(UsualStart(starts([(15, 0), (17, 0), (18, 0)]))?.isSteady == true)
    }

    @Test("a start just after midnight reminds the same day")
    func midnight() {
        #expect(UsualStart.reminder(for: 15) == 0)
    }
}
