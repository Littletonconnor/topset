import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("A lift's sky, worked out once")
struct SkyPictureTests {
    private func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    /// A workout every third day.
    private func lift(_ count: Int) -> LiftDots {
        LiftDots(
            ExerciseHistory(
                (0..<count).map { index in
                    let load = Double(135 + index % 120)
                    return (
                        id: "d\(index)", date: day(index * 3),
                        sets: [SetInput(type: .working, loadLb: load, reps: 8, rpe: 8)]
                    )
                },
                traits: ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)),
            since: .distantPast)
    }

    @Test("it says the weight now until a dot is touched, then that workout")
    func words() throws {
        let lift = lift(5)
        let picture = SkyPicture(lift, width: 402)
        #expect(picture.words(touching: nil) == LiftSkyWords(lift))
        #expect(picture.mark == lift.mark)
        let first = try #require(lift.dots.first)
        #expect(picture.words(touching: first).number == "135")
    }

    @Test("nothing logged draws nothing and marks nothing")
    func empty() {
        let picture = SkyPicture(lift(0), width: 402)
        #expect(picture.mark == nil && picture.dates.months.isEmpty && picture.dates.last == nil)
    }

    @Test("touching a dot fits in a frame with ten years of workouts")
    func quick() throws {
        let picture = SkyPicture(lift(1_040), width: 402)
        let clock = ContinuousClock()
        // What a touch does on the main thread; a frame's budget is 8 ms. The fastest run: the shared
        // CI machine stalls now and then.
        let times = (0..<10).map { run in
            clock.measure {
                guard let dot = picture.lift.nearest(day(run * 300 + 1)) else { return }
                _ = picture.words(touching: dot)
                _ = picture.plot.point(dot, picture.lift.measure)
            }
        }
        #expect(try #require(times.min()) < .milliseconds(8))
    }
}
