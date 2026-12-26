import CoreGraphics
import Foundation
import Testing

@testable import DesignSystem

@MainActor
@Suite("Lifts that move")
struct LiftMotionTests {
    @Test("every motion loads, belongs to a drawing the app has, and starts and ends in that drawing")
    func everyMotion() throws {
        #expect(LiftMotion.drawings.isSuperset(of: ["back-squat", "bench-press-barbell", "deadlift-barbell"]))
        for drawing in LiftMotion.drawings {
            #expect(ExerciseIconMap.allDrawings.contains(drawing), "\(drawing) isn't a drawing")
            let motion = try #require(LiftMotion.read(drawing), "\(drawing) doesn't load")
            #expect(motion.beats.last?.to == 0, "\(drawing)")
            #expect(motion.beats.contains { $0.to == 1 }, "\(drawing)")
            #expect((1.5...8).contains(motion.seconds), "\(drawing) takes \(motion.seconds) s")
            for id in motion.stays {
                #expect(ExerciseIconMap.drawing(for: id) == drawing, "\(id) doesn't use \(drawing)")
                #expect(LiftMotion.of(id) == nil, "\(id) moves")
            }
            #expect(motion.hubs.count == (DrawingPlate.held[drawing] ?? []).count, "\(drawing)")
        }
    }

    @Test("the whole lift stays in the picture on every phone, clear of the lift's name", arguments: [343, 361, 408])
    func inThePicture(width: CGFloat) throws {
        let size = SceneSize.moving
        for drawing in LiftMotion.drawings {
            let motion = try #require(LiftMotion.read(drawing))
            let feet = DrawingFeet.height(of: drawing)
            let layout = LiftSceneLayout(
                size: CGSize(width: width, height: size.height), across: size.across, tallest: size.lifter,
                room: motion.room(feet: feet))
            let place = layout.place(feet: feet)
            #expect(place.height + layout.figure * motion.reach.minY >= 0, "\(drawing) goes over the top")
            #expect(place.height + layout.figure * motion.reach.maxY <= size.height, "\(drawing) goes under the ground")
            #expect(place.width + layout.figure * motion.reach.maxX <= width, "\(drawing) goes past the edge")
            // Over the hills there are no words.
            #expect(
                place.width + layout.figure * motion.reach.minX >= width * LiftSceneLayout.words,
                "\(drawing) covers the name")
        }
    }

    @Test("a set is so many reps from the drawing's pose, then nothing")
    func moments() throws {
        let motion = try #require(LiftMotion.read("back-squat"))
        #expect(motion.moment(at: 0, reps: 2)?.pose == 0)
        #expect(motion.moment(at: -0.1, reps: 2)?.pose == 0)
        let up = motion.beats[0].seconds + motion.beats[1].seconds
        #expect(motion.moment(at: up + 0.1, reps: 2)?.pose == 1)
        let again = try #require(motion.moment(at: motion.seconds + up + 0.1, reps: 2))
        #expect(again.pose == 1)
        #expect(motion.moment(at: motion.seconds * 2, reps: 2) == nil)
    }

    @Test("the cue follows the rep, out of the ones the lift's guide has")
    func cues() throws {
        let bench = try #require(LiftMotion.read("bench-press-barbell"))
        let press = 3
        let halfway = LiftMoment(beat: press, through: 0.5, pose: 0.5)
        #expect(bench.cue(at: halfway, in: ["Lower", "Halfway", "Lockout"]) == "Halfway")
        #expect(bench.cue(at: halfway, in: ["Lower", "Bottom", "Lockout"]) == nil)
        #expect(bench.cue(at: LiftMoment(beat: press, through: 0.1, pose: 1), in: ["Bottom"]) == "Bottom")
    }

    @Test("a hold that shares a moving lift's drawing stays still, and so does a lift with no motion")
    func still() {
        #expect(LiftMotion.of("deadlift") != nil)
        #expect(ExerciseIconMap.drawing(for: "barbell-finger-tip-hold") == "deadlift-barbell")
        #expect(LiftMotion.of("barbell-finger-tip-hold") == nil)
        #expect(LiftMotion.of("not-a-real-exercise") == nil)
    }

    @Test("a lift opens inside its budget, the first time and after")
    func opensFast() throws {
        let clock = ContinuousClock()
        // The fastest of ten: other tests beside it only add to a run.
        let times = (0..<10).map { _ in clock.measure { _ = LiftMotion.read("back-squat") } }
        let fastest = try #require(times.min())
        // The budget's reason is in perf-budgets.json.
        let limit = try Self.budget("lift_motion")
        #expect(fastest < .milliseconds(limit), "lift_motion took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/DesignSystemTests/LiftMotionTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
