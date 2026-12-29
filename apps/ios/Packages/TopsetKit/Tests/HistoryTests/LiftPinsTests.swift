import Foundation
import Store
import Testing
import Training

@testable import DesignSystem
@testable import History

@MainActor
@Suite("A lift's workouts as loading pins")
struct LiftPinsTests {
    private let calendar = Calendar.iso
    /// Monday, Dec 28, 2026.
    private let now = Calendar.iso.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 12)) ?? .now

    private func ago(_ days: Int) -> Date { now.addingTimeInterval(-Double(days) * 86_400) }

    /// One workout a day given, each with one working set.
    private func lift(
        _ loads: [(ago: Int, load: Double)], tracking: Tracking = .weightReps, over period: ExerciseScreen.Period = .all
    ) -> LiftDots {
        LiftDots(
            ExerciseHistory(
                loads.map {
                    (
                        id: "\($0.ago)", date: ago($0.ago),
                        sets: [SetInput(type: .working, loadLb: $0.load, reps: 8, rpe: 8)]
                    )
                }, traits: ExerciseTraits(tracking: tracking, loadingType: .barbell, laterality: .bilateral)),
            since: period.start(from: now), now: now)
    }

    private func pins(_ loads: [(ago: Int, load: Double)], over period: ExerciseScreen.Period = .all) -> LiftPins {
        LiftPins(lift(loads, over: period), over: period, now: now)
    }

    /// Every fourth day for this many days.
    private func steady(_ days: Int) -> [(ago: Int, load: Double)] {
        stride(from: days, through: 0, by: -4).map { (ago: $0, load: 200) }
    }

    @Test("a few workouts get a pin each, gold where one beat all before it")
    func workouts() {
        let pins = pins([(21, 185), (14, 195), (7, 190), (0, 200)], over: .sixMonths)
        #expect(pins.each == .workout)
        #expect(pins.pins.map(\.added) == [0, 10, 0, 5])
        #expect(pins.tallest == 200 && pins.plate == 10)
        #expect(pins.drawn().map(\.note) == Array(repeating: "× 8", count: 4))
        #expect(pins.drawn().map(\.name) == ["Dec 7", "14", "21", "28"])
        #expect(pins.caption() == "Gold is what you added")
        #expect(pins.caption(friend: "Maya") == "Gold is what Maya added")
    }

    @Test("more of them share a pin, never more than a page has room for")
    func grouped() {
        #expect(pins(steady(28), over: .month).each == .workout)
        let daily = pins((0...27).reversed().map { (ago: $0, load: 200) }, over: .month)
        #expect(daily.each == .week && daily.pins.count <= 6)
        let half = pins(steady(170), over: .sixMonths)
        #expect(half.each == .month && half.pins.count == 6)
        #expect(half.drawn().map(\.name) == ["Jul", "Aug", "Sep", "Oct", "Nov", "Dec"])
        let year = pins(steady(340), over: .year)
        #expect(year.each == .month && year.pins.count == 12)
        #expect(year.drawn().first?.name == "J")
        #expect(year.pins.map(\.dots.count).reduce(0, +) == steady(340).count)
        #expect(pins(steady(900)).each == .quarter)
        #expect(pins(steady(900)).drawn().compactMap(\.name) == ["2024", "2025", "2026"])
        #expect(pins(steady(2000)).each == .year)
        let decades = pins(steady(7000))
        #expect(decades.each == .year && decades.pins.count == LiftPins.most)
    }

    @Test("a month off is a bare pin, and a warm-up day never sets a month's height")
    func gaps() throws {
        let days = [170, 165, 160, 155, 60, 55, 50, 45, 5].map { (ago: $0, load: 200.0) } + [(ago: 1, load: 60)]
        let pins = pins(days, over: .sixMonths)
        #expect(pins.each == .month)
        #expect(pins.pins.contains { $0.best == nil })
        let last = try #require(pins.pins.last)
        #expect(last.best?.value == 200)
        #expect(last.dots.count == 2)
    }

    @Test("the first and latest numbers stand over many pins, every one over a few")
    func numbers() {
        let year = pins(steady(340), over: .year).drawn()
        #expect(year.filter { $0.showsNumber }.map(\.id) == [0, 11])
        #expect(pins([(7, 190), (0, 200)]).drawn().allSatisfy { $0.showsNumber })
        // Six long numbers would run together; five stand clear.
        let long = [(35, 236.5), (28, 251.5), (21, 264.5), (14, 279.5), (7, 294.5), (0, 319.5)]
        #expect(pins(long).drawn().filter { $0.showsNumber }.map(\.id) == [0, 5])
        #expect(pins(Array(long.dropFirst())).drawn().allSatisfy { $0.showsNumber })
    }

    @Test("less help is a shorter stack with nothing on top of it")
    func help() {
        let pins = LiftPins(lift([(14, 60), (7, 50), (0, 40)], tracking: .assistedReps), over: .all, now: now)
        #expect(pins.pins.allSatisfy { $0.added == 0 })
        #expect(pins.drawn().map(\.height) == [1, 50.0 / 60, 40.0 / 60])
        #expect(pins.caption() == "Shorter is less help")
    }

    @Test(
        "a plate is a round number that keeps the tallest stack to a couple of dozen",
        arguments: [12, 95, 405, 1_050])
    func plates(load: Double) {
        let pins = pins([(7, load), (0, load)])
        #expect(pins.tallest / pins.plate <= 22)
        #expect(pins.plate >= 0.5)
    }

    @Test("no workouts, no pins")
    func empty() {
        #expect(pins([(60, 200)], over: .month).pins.isEmpty)
        #expect(pins([]).drawn().isEmpty)
    }
}
