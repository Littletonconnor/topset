import Testing

@testable import Training

@Suite("Where a lift hurts, and the way back")
struct SoreSpotTests {
    @Test("a lift asks about the joints it loads, then its own muscle")
    func spots() {
        #expect(
            SoreSpot.spots(pattern: "horizontal_push", mainMuscle: "chest") == [.shoulder, .elbow, .wrist, .muscle])
        #expect(SoreSpot.spots(pattern: "squat", mainMuscle: "quads") == [.knee, .hip, .lowerBack, .muscle])
        // Shoulder already says front delts.
        #expect(SoreSpot.spots(pattern: "vertical_push", mainMuscle: "front_delts") == [.shoulder, .elbow, .wrist])
        #expect(SoreSpot.spots(pattern: "core_flexion", mainMuscle: "abs") == [.lowerBack, .hip, .muscle])
        #expect(SoreSpot.spots(pattern: "something_new", mainMuscle: "chest") == [.muscle])
    }

    @Test("a sore shoulder on the bench gets palms facing in, and the next one when the gym has no dumbbells")
    func easier() throws {
        let first = try #require(EasierLift.lift(for: .shoulder, mainMuscle: "chest") { _ in true })
        #expect(first.id == "neutral-grip-dumbbell-bench-press")
        let machine = try #require(
            EasierLift.lift(for: .shoulder, mainMuscle: "chest") { !$0.contains("dumbbell") })
        #expect(machine.id == "neutral-grip-machine-chest-press")
    }

    @Test("a sore muscle rests, and so does one with no lift that spares the joint")
    func rests() {
        #expect(EasierLift.lift(for: .muscle, mainMuscle: "chest") { _ in true } == nil)
        #expect(EasierLift.lift(for: .lowerBack, mainMuscle: "lower_back") { _ in true } == nil)
        #expect(EasierLift.lift(for: .knee, mainMuscle: nil) { _ in true } == nil)
    }

    @Test("every reason fits two lines and no list repeats a lift")
    func copy() {
        for spot in SoreSpot.allCases {
            for muscle in Muscle.allCases {
                let lifts = EasierLift.lifts(for: spot, muscle)
                #expect(lifts.allSatisfy { $0.cue.count <= 80 && $0.cue.hasSuffix(".") })
                #expect(Set(lifts.map(\.id)).count == lifts.count)
            }
        }
    }

    @Test("195 on the bar comes back at 115, 145, 175, then 195")
    func wayBack() {
        let gym = WeightUnit.pounds.standardGym
        #expect(WayBack.loads(from: 195, loadingType: .barbell, gym: gym) == [115, 145, 175, 195])
        // An empty bar can't go lighter.
        #expect(WayBack.loads(from: 45, loadingType: .barbell, gym: gym) == [45, 45, 45, 45])
        #expect(WayBack.reps(from: 10, share: 0.6) == 6)
        #expect(WayBack.reps(from: 1, share: 0.6) == 1)
    }
}
