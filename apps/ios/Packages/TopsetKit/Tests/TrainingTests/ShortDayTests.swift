import Testing

@testable import Training

@Suite("A short day")
struct ShortDayTests {
    private typealias Lift = ShortDay.Lift

    /// Bench, row, overhead press, pulldown and curl: about 55 minutes.
    private let upper: [ShortDay.Lift] = [
        ShortDay.Lift(region: .push, sets: 4, restSeconds: 180), .init(region: .pull, sets: 4, restSeconds: 150),
        .init(region: .push, sets: 3, restSeconds: 150), .init(region: .pull, sets: 3, restSeconds: 120),
        .init(region: nil, sets: 3, restSeconds: 90),
    ]

    @Test("keeps two sets of the lifts that fit, and time left over gives sets back first lift first")
    func fits() {
        #expect(ShortDay.sets(upper, minutes: 20) == [2, 2, 0, 0, 0])
        #expect(ShortDay.sets(upper, minutes: 25) == [2, 2, 2, 0, 0])
        #expect(ShortDay.sets(upper, minutes: 30) == [2, 2, 2, 2, 0])
        #expect(ShortDay.sets(upper, minutes: 40) == [3, 2, 2, 2, 2])
        #expect(ShortDay.sets(upper, minutes: 90) == [4, 4, 3, 3, 3])
    }

    @Test("what is kept never takes longer than the time picked, warm-up included")
    func staysInside() {
        for minutes in ShortDay.choices(upper) {
            let kept = zip(upper, ShortDay.sets(upper, minutes: minutes)).compactMap { lift, sets in
                sets == 0 ? nil : Lift(region: lift.region, sets: sets, restSeconds: lift.secondsPerSet - 45)
            }
            #expect(ShortDay.seconds(kept) <= minutes * 60)
        }
    }

    @Test("a part of the body nothing covers yet comes before a second push, then a muscle being brought up")
    func order() {
        let full = [
            Lift(region: .push, sets: 3, restSeconds: 150), Lift(region: .push, sets: 3, restSeconds: 150),
            Lift(region: nil, sets: 3, restSeconds: 90), Lift(region: nil, isFocus: true, sets: 3, restSeconds: 90),
            Lift(region: .legs, sets: 3, restSeconds: 180), Lift(region: .pull, sets: 3, restSeconds: 150),
        ]
        #expect(ShortDay.order(full) == [0, 4, 5, 3, 1, 2])
    }

    @Test("a day of 25 minutes or less has nothing to cut")
    func choices() {
        #expect(ShortDay.choices(upper) == [40, 30, 25, 20])
        #expect(ShortDay.choices([Lift(region: .push, sets: 4, restSeconds: 180)]) == [])
        #expect(ShortDay.choices([]) == [])
    }

    @Test("running late, logged sets stay and the lift under way comes first")
    func midWorkout() {
        var late = upper
        late[0].logged = 4
        late[1].logged = 1
        // 10 minutes: the row's second set, two sets of overhead press, nothing else.
        #expect(ShortDay.sets(late, minutes: 10) == [4, 2, 2, 0, 0])
        #expect(ShortDay.choicesLeft(late) == [20, 15, 10])
        #expect(ShortDay.sets(late, minutes: 1) == [4, 1, 0, 0, 0])
    }

    @Test("however short the time, one lift is left to do")
    func atLeastOne() {
        #expect(ShortDay.sets(upper, minutes: 5) == [2, 0, 0, 0, 0])
        #expect(ShortDay.sets([], minutes: 20) == [])
    }

    @Test("a lift planned for one set keeps one")
    func singleSets() {
        let day = [Lift(region: .legs, sets: 1, restSeconds: 180), Lift(region: .push, sets: 1, restSeconds: 150)]
        #expect(ShortDay.sets(day, minutes: 20) == [1, 1])
    }

    @Test("big lifts are read from the movement, small ones cover nothing")
    func regions() {
        #expect(ShortDay.Region(movementPattern: "dip", mechanic: .compound) == .push)
        #expect(ShortDay.Region(movementPattern: "hinge", mechanic: .compound) == .legs)
        #expect(ShortDay.Region(movementPattern: "vertical_pull", mechanic: .compound) == .pull)
        #expect(ShortDay.Region(movementPattern: "hip_extension", mechanic: .isolation) == nil)
        #expect(ShortDay.Region(movementPattern: nil, mechanic: .compound) == nil)
    }
}
