import Contracts
import Testing
import Training

@testable import Store

@Suite("Run figures")
struct RunFigureTests {
    private let detail = RunDetailRecord(avgBpm: 110, maxBpm: 130, elevationGainM: 30, steps: 950, splits: [])

    @Test("mile time and speed lead, and what was not measured is left out")
    func measured() {
        let bare = RunFigure.all(
            .init(exerciseID: RunExercises.walk, metres: RunUnit.mi.metres, seconds: 1200, detail: nil), unit: .mi)
        #expect(bare.map(\.value) == ["20:00", "3.0"])
        #expect(
            RunFigure.all(.init(exerciseID: RunExercises.walk, metres: 1000, seconds: nil, detail: nil), unit: .mi)
                .isEmpty)
        let full = RunFigure.all(
            .init(exerciseID: RunExercises.walk, metres: RunUnit.mi.metres, seconds: 1200, detail: detail), unit: .mi)
        #expect(full.map(\.value) == ["20:00", "3.0", "110", "130", "950", "98"])
        #expect(full.map(\.unit) == [nil, "mph", "bpm", "bpm", nil, "ft"])
    }

    @Test("a ride has a speed and no mile time, a rower its 500 m time, and a class neither")
    func offFoot() {
        let ride = RunFigure.all(
            .init(exerciseID: "outdoor-cycling", metres: RunUnit.mi.metres * 10, seconds: 3600, detail: nil), unit: .mi)
        #expect(ride.map(\.label) == ["Avg speed"])
        #expect(ride.first?.value == "10.0")
        let row = RunFigure.all(
            .init(exerciseID: "rowing-machine", metres: 5000, seconds: 1200, detail: nil), unit: .mi)
        #expect(row.map(\.label) == ["500 m time"])
        #expect(row.first?.value == "2:00")
        #expect(
            RunFigure.all(.init(exerciseID: "hiit-class", metres: 0, seconds: 1800, detail: nil), unit: .mi).isEmpty)
    }

    @Test("a distance reads in the unit its machine shows, and a class has none")
    func distance() throws {
        let row = try #require(RunFigure.distance(4180, exerciseID: "rowing-machine"))
        #expect(row.value == "4,180" && row.unit == "m")
        #expect(RunFigure.distance(0, exerciseID: "spin-bike") == nil)
    }

    @Test("kilometres read in km/h and metres")
    func metric() {
        let figures = RunFigure.all(
            .init(exerciseID: RunExercises.walk, metres: 1000, seconds: 600, detail: detail), unit: .km)
        #expect(figures.map(\.label).prefix(4) == ["Km time", "Avg speed", "Avg heart rate", "Max heart rate"])
        #expect(figures.map(\.unit) == [nil, "km/h", "bpm", "bpm", nil, "m"])
    }

    @Test("speed is kept to the tenth it is shown in, and 500 m to the second")
    func speeds() {
        #expect(RunFigure.speed(metres: 9 * RunUnit.mi.metres, seconds: 2415, unit: .mi) == 13.4)
        #expect(RunFigure.speed(metres: 9000, seconds: nil, unit: .km) == nil)
        #expect(RunFigure.splitTime(metres: 2000, seconds: 499) == 125)
        #expect(RunFigure.splitTime(metres: 0, seconds: 499) == nil)
    }
}
