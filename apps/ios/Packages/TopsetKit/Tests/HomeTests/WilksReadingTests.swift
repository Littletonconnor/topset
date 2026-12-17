import Foundation
import Store
import Testing
import Training

@testable import Home

@Suite("Wilks on Home")
struct WilksReadingTests {
    private let now = Date(timeIntervalSince1970: 1_797_400_000)

    private func day(_ back: Double) -> Date { now.addingTimeInterval(-back * 86_400) }

    private func lift(_ id: String, _ points: [Double], days: [Double]) -> HomeData.Lift {
        HomeData.Lift(
            exerciseID: id, name: id, e1rmLb: points.last ?? 0, changeLb: nil, points: points,
            asOf: day(days.last ?? 0), dates: days.map(day))
    }

    private func data(deadlift: Bool = true, weighIn: Bool = true) -> HomeData {
        var data = HomeData()
        data.now = now
        data.lifts["back-squat"] = lift("back-squat", [355, 365], days: [35, 2])
        data.lifts["barbell-bench-press"] = lift("barbell-bench-press", [250, 255], days: [34, 1])
        if deadlift { data.lifts["deadlift"] = lift("deadlift", [445, 455], days: [33, 0]) }
        // A front squat is a variation: it never counts.
        data.lifts["front-squat"] = lift("front-squat", [300], days: [0])
        if weighIn { data.bodyweights = [BodyEntry(localDate: LocalDate.string(for: now), value: 182.4)] }
        return data
    }

    @Test("squat, bench press and deadlift make the score, scaled by body weight")
    func score() throws {
        let wilks = try WilksReading.read(data(), scale: .men).get()
        #expect(wilks.totalLb == 1075)
        #expect(wilks.score == 326.1)
        #expect(wilks.parts.map(\.name) == ["Squat", "Bench press", "Deadlift"])
        #expect(wilks.parts.map(\.points) == [110.7, 77.4, 138.0])
    }

    @Test("the score 4 weeks back gives the change, and the line runs once all three have a max")
    func change() throws {
        let wilks = try WilksReading.read(data(), scale: .men).get()
        #expect(wilks.series.count == 4)
        let then = Wilks.points(1050, bodyweightLb: 182.4, scale: .men)
        #expect(abs((wilks.change4w ?? 0) - (326.1 - then)) < 0.01)
    }

    @Test("before a score: a missing lift first, then body weight, then the scale")
    func missing() {
        #expect(throws: WilksReading.Missing.lifts(["Deadlift"])) {
            try WilksReading.read(data(deadlift: false), scale: .men).get()
        }
        #expect(throws: WilksReading.Missing.bodyweight) {
            try WilksReading.read(data(weighIn: false), scale: .men).get()
        }
        #expect(throws: WilksReading.Missing.scale) { try WilksReading.read(data(), scale: nil).get() }
    }

    @Test("the card reads what Home worked out: what's missing first, then the lifter's scale")
    func card() {
        var home = data()
        home.wilks[.men] = try? WilksReading.read(home, scale: .men).get()
        #expect((try? WilksReading.reading(home, scale: .men).get())?.score == 326.1)
        #expect(throws: WilksReading.Missing.scale) { try WilksReading.reading(home, scale: nil).get() }
        home.wilksMissing = .bodyweight
        #expect(throws: WilksReading.Missing.bodyweight) { try WilksReading.reading(home, scale: .men).get() }
    }
}
