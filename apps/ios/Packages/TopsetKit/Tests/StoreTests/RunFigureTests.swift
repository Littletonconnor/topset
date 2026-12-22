import Contracts
import Testing
import Training

@testable import Store

@Suite("Run figures")
struct RunFigureTests {
    private let detail = RunDetailRecord(avgBpm: 110, maxBpm: 130, elevationGainM: 30, steps: 950, splits: [])

    @Test("mile time and speed lead, and what was not measured is left out")
    func measured() {
        let bare = RunFigure.all(metres: RunUnit.mi.metres, seconds: 1200, detail: nil, unit: .mi)
        #expect(bare.map(\.value) == ["20:00", "3.0"])
        #expect(RunFigure.all(metres: 1000, seconds: nil, detail: nil, unit: .mi).isEmpty)
        let full = RunFigure.all(metres: RunUnit.mi.metres, seconds: 1200, detail: detail, unit: .mi)
        #expect(full.map(\.value) == ["20:00", "3.0", "110", "130", "950", "98"])
        #expect(full.map(\.unit) == [nil, "mph", "bpm", "bpm", nil, "ft"])
    }

    @Test("kilometres read in km/h and metres")
    func metric() {
        let figures = RunFigure.all(metres: 1000, seconds: 600, detail: detail, unit: .km)
        #expect(figures.map(\.label).prefix(4) == ["Km time", "Avg speed", "Avg heart rate", "Max heart rate"])
        #expect(figures.map(\.unit) == [nil, "km/h", "bpm", "bpm", nil, "m"])
    }
}
