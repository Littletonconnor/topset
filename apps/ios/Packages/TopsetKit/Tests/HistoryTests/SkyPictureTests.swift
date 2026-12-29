import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("A lift's picture, worked out once")
struct SkyPictureTests {
    /// Monday, Dec 28, 2026.
    private let now = Calendar.iso.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 12)) ?? .now

    /// A workout every third day up to today, a pound heavier each time.
    private func lift(_ count: Int) -> LiftDots {
        LiftDots(
            ExerciseHistory(
                (0..<count).map { index in
                    (
                        id: "d\(index)", date: now.addingTimeInterval(-Double(count - 1 - index) * 3 * 86_400),
                        sets: [SetInput(type: .working, loadLb: Double(135 + index), reps: 8, rpe: 8)]
                    )
                },
                traits: ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)),
            since: .distantPast, now: now)
    }

    @Test("it says the weight now until a pin is touched, then that workout or month")
    func words() throws {
        let few = SkyPicture(lift(5), over: .all, now: now)
        #expect(few.words(touching: nil) == LiftSkyWords(few.lift, now: now))
        #expect(few.words(touching: 0).number == "135")
        #expect(few.words(touching: 99) == few.words)
        let many = SkyPicture(lift(40), over: .year, now: now)
        let last = many.words(touching: many.drawn.count - 1, now: now)
        #expect(last.number == "174" && last.unit == "lb")
        #expect(last.change == .note("Best in December · 10 workouts"))
    }

    @Test("a day finds the pin it is on")
    func day() {
        let picture = SkyPicture(lift(5), over: .all, now: now)
        #expect(picture.pin(on: LocalDate.string(for: now)) == 4)
        #expect(picture.pin(on: "1999-01-01") == nil)
    }

    @Test("nothing logged draws nothing")
    func empty() {
        let picture = SkyPicture(lift(0), over: .year, now: now)
        #expect(picture.drawn.isEmpty && picture.caption == nil)
        #expect(picture.words(touching: 0) == picture.words)
    }

    @Test("touching a pin fits in a frame with ten years of workouts")
    func quick() throws {
        let picture = SkyPicture(lift(1_040), over: .all, now: now)
        let clock = ContinuousClock()
        // What a touch does on the main thread; a frame's budget is 8 ms. The fastest run: the shared
        // CI machine stalls now and then.
        let times = (0..<10).map { run in clock.measure { _ = picture.words(touching: run) } }
        #expect(try #require(times.min()) < .milliseconds(8))
    }
}
