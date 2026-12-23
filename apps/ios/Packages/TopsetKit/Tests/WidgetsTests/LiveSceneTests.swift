import Activities
import Testing

@testable import Widgets

@Suite("The picture in a Live Activity")
struct LiveSceneTests {
    @Test("shows the next lift, the way back once all is logged, and a squat before anything")
    func lifts() {
        #expect(LiveActivitySamples.resting.sceneID == "deadlift")
        #expect(LiveActivitySamples.allLogged.sceneID == "front-rack-carry")
        let empty = WorkoutActivityAttributes.ContentState(
            name: "Workout", setsDone: 0, setsTotal: 0, next: nil, restEndsAt: nil, restSeconds: 0)
        #expect(empty.sceneID == "back-squat")
        #expect(RunActivitySamples.run.sceneID == "run")
    }

    @Test("a run's figures share one line, and only the known ones are on it")
    func pace() {
        #expect(RunActivitySamples.running.paceLine(leadsWithDistance: false) == "8:52 a mile · 148 bpm")
        #expect(RunActivitySamples.paused.paceLine(leadsWithDistance: true) == "2.72 mi · 8:52 a mile")
    }
}
