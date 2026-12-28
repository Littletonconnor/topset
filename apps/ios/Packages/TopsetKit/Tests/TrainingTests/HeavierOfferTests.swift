import Testing

@testable import Training

@Suite("Heavier sets after one past its reps")
struct HeavierOfferTests {
    private struct Case {
        var rpe: Double?
        var changes = 0
        var ceiling: Double?
        var kit = InSession.Kit(.barbell, .standard)
    }

    private static func offer(
        _ load: Double, _ reps: Int, of target: Bounds, _ with: Case = Case()
    ) -> HeavierOffer.Next? {
        HeavierOffer.next(
            after: .init(
                loadLb: load, reps: reps, rpe: with.rpe, target: target, hardest: 9, changes: with.changes),
            ceilingLb: with.ceiling, kit: with.kit)
    }

    private static let triple = Bounds(min: 3, max: 3)
    private static let dumbbells = InSession.Kit(.dumbbell, .standard)

    @Test("5 reps on a set of 3 at 275 goes to 285, and 6 or more to no more than 5% up")
    func triples() {
        #expect(Self.offer(275, 5, of: Self.triple) == .init(loadLb: 285, reps: 3, extra: 2))
        #expect(Self.offer(275, 6, of: Self.triple)?.loadLb == 285)
        #expect(Self.offer(275, 12, of: Self.triple)?.loadLb == 285)
        #expect(Self.offer(400, 12, of: Self.triple)?.loadLb == 420)
    }

    @Test("one rep over says nothing, and long sets take more")
    func extraReps() {
        #expect(Self.offer(275, 4, of: Self.triple) == nil)
        #expect(Self.offer(200, 17, of: Bounds(min: 12, max: 15)) == nil)
        #expect(Self.offer(200, 18, of: Bounds(min: 12, max: 15)) != nil)
        #expect(Self.offer(200, 23, of: Bounds(min: 15, max: 20)) == nil)
        #expect(Self.offer(200, 24, of: Bounds(min: 15, max: 20)) != nil)
    }

    @Test("a set rated harder than its target offers nothing; one inside it does")
    func rated() {
        #expect(Self.offer(275, 5, of: Self.triple, Case(rpe: 10)) == nil)
        #expect(Self.offer(275, 5, of: Self.triple, Case(rpe: 9)) != nil)
    }

    @Test("never past the ceiling, and nothing when the ceiling is where the lifter is")
    func ceiling() {
        #expect(Self.offer(275, 5, of: Self.triple, Case(ceiling: 290))?.loadLb == 285)
        #expect(Self.offer(275, 5, of: Self.triple, Case(ceiling: 280))?.loadLb == 280)
        #expect(Self.offer(275, 5, of: Self.triple, Case(ceiling: 275)) == nil)
    }

    @Test("at most twice in a workout")
    func twice() {
        #expect(Self.offer(285, 5, of: Self.triple, Case(changes: 1)) != nil)
        #expect(Self.offer(295, 5, of: Self.triple, Case(changes: 2)) == nil)
    }

    @Test("the next dumbbell up only when the set says the reps are there, with fewer to aim for")
    func dumbbells() {
        let range = Bounds(min: 8, max: 10)
        #expect(Self.offer(65, 12, of: range, Case(kit: Self.dumbbells)) == .init(loadLb: 70, reps: 9, extra: 2))
        #expect(Self.offer(20, 12, of: range, Case(kit: Self.dumbbells)) == nil)
    }

    @Test("help on an assisted lift, added weight and the heaviest dumbbell never move")
    func leftAlone() {
        #expect(
            Self.offer(50, 15, of: Bounds(min: 8, max: 10), Case(kit: .init(.machine, .standard, assisted: true)))
                == nil)
        #expect(Self.offer(25, 15, of: Bounds(min: 8, max: 10), Case(kit: .init(.bodyweight, .standard))) == nil)
        let heaviest = GymInput.standard.dumbbells.maxLb
        #expect(Self.offer(heaviest, 15, of: Bounds(min: 8, max: 10), Case(kit: Self.dumbbells)) == nil)
    }
}
