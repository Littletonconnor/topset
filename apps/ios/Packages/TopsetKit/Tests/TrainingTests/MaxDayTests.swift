import Testing

@testable import Training

@Suite("Building up to a max day")
struct MaxDayTests {
    @Test("the six weeks count back from the day, which is in none of them")
    func weeks() {
        #expect(MaxDay.week(daysOut: 41) == 1)
        #expect(MaxDay.week(daysOut: 35) == 1)
        #expect(MaxDay.week(daysOut: 34) == 2)
        #expect(MaxDay.week(daysOut: 13) == 5)
        #expect(MaxDay.week(daysOut: 7) == 5)
        #expect(MaxDay.week(daysOut: 6) == 6)
        #expect(MaxDay.week(daysOut: 42) == nil)
        #expect(MaxDay.week(daysOut: 0) == nil)
        #expect(MaxDay.week(daysOut: -3) == nil)
    }

    @Test("the two days before are for rest")
    func rest() {
        #expect([-1, 0, 1, 2, 3].map(MaxDay.isRest) == [false, true, true, true, false])
    }

    @Test("each week is heavier for fewer reps, then the last one is light")
    func doses() {
        let heavy = (1...6).map(MaxDay.heavy)
        #expect(heavy.map { $0.single ?? $0.pct } == [75, 80, 85, 90, 94, 70])
        #expect(heavy.map(\.allSets) == [4, 5, 4, 4, 3, 2])
        #expect(heavy.map(\.reps) == [5, 4, 3, 3, 2, 2])
        #expect(MaxDay.light(week: 2) == .init(sets: 3, reps: 4, pct: 72, rpe: 7))
        #expect(MaxDay.light(week: 5).single == nil)
        #expect(MaxDay.light(week: 6) == MaxDay.heavy(week: 6))
    }

    @Test("four workouts a week put the last heavy deadlift first and the bench last")
    func heavyDays() {
        // Monday, Tuesday, Thursday and Friday before a Saturday.
        #expect(MaxDay.heavyDay(.squat, in: [11, 8]) == 8)
        #expect(MaxDay.heavyDay(.deadlift, in: [11, 8]) == 11)
        #expect(MaxDay.heavyDay(.bench, in: [12, 9]) == 9)
        #expect(MaxDay.heavyDay(.bench, in: [40, 37]) == 37)
        #expect(MaxDay.heavyDay(.squat, in: []) == nil)
    }

    @Test("other lifts stay as they are until week 5, then do half, then rest")
    func others() {
        #expect((1...6).map { MaxDay.otherSets(3, week: $0) } == [3, 3, 3, 3, 2, 0])
        #expect(MaxDay.otherSets(1, week: 5) == 1)
    }

    @Test(
        "week 5's single sets the three attempts",
        arguments: [
            (295.0, 8.0, [295.0, 315, 325]), (230, 8, [230, 245, 255]), (385, 8, [385, 410, 425]),
            (295, 9, [285, 305, 315]),
        ])
    func attempts(single: Double, rpe: Double, loads: [Double]) {
        #expect(MaxDay.Attempts(maxLb: MaxDay.max(single: single, rpe: rpe), step: 5).loads == loads)
    }

    @Test("a light lift's attempts still go up each time")
    func small() {
        #expect(MaxDay.Attempts(maxLb: 65, step: 5).loads == [60, 65, 70])
    }

    @Test("what was left after an attempt picks the next")
    func next() {
        let after = { MaxDay.next(after: 315, left: $0, planned: 325, step: 5) }
        #expect(MaxDay.Left.allCases.map(after) == [320, 325, 330])
        #expect(MaxDay.next(after: 295, left: .twoOrMore, planned: 315, step: 5) == 315)
        #expect(MaxDay.next(after: 60, left: .one, planned: nil, step: 5) == 65)
        #expect(MaxDay.Left.allCases.map(\.rpe) == [10, 9, 8])
    }
}
