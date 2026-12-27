import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Cardio's charts")
struct CardioChartTests {
    /// Thursday, Dec 24, 2026.
    private let today = "2026-12-24"

    private func buckets(_ span: CardioSpan) -> CardioBuckets {
        CardioBuckets(span, today: today, first: "2025-01-01")
    }

    private func steps(_ steps: [String: Int], _ span: CardioSpan = .week) -> CardioChart? {
        CardioChart.steps(steps, in: buckets(span))
    }

    private func rate(_ runs: [RunSummary], _ span: CardioSpan) -> CardioChart? {
        CardioChart.rate(
            runs.sorted { $0.startedAt > $1.startedAt }, in: buckets(span), unit: .mi)
    }

    @Test("steps are an average day, without today, which isn't over")
    func stepsAverage() throws {
        let chart = try #require(
            steps(["2026-12-21": 9000, "2026-12-22": 10_000, "2026-12-23": 8000, today: 2000, "2026-12-16": 8000]))
        #expect(chart.number == "9,000" && chart.unit == "a day")
        #expect(chart.gained == "1,000 more" && chart.detail == "than last week")
        #expect(chart.bars.map(\.number).prefix(4) == ["9,000", "10,000", "8,000", "2,000"])
        #expect(chart.bars.map(\.isEmpty) == [false, false, false, false, true, true, true])
        #expect(chart.marked == today)
        #expect(chart.bars[1].share == 1 && chart.bars[0].share == 0.9)
        // On the first day there is nothing else.
        #expect(steps([today: 2000])?.number == "2,000")
        #expect(steps([:]) == nil)
    }

    @Test("fewer steps than before are said without a verdict")
    func fewer() throws {
        let chart = try #require(steps(["2026-12-21": 7000, "2026-12-15": 8000]))
        #expect(chart.gained == nil && chart.detail == "8,000 last week")
    }

    @Test("a bar of a longer span is an average day of it")
    func months() throws {
        let chart = try #require(
            steps(["2026-11-02": 6000, "2026-11-03": 8000, "2026-12-02": 9000, "2025-11-03": 5000], .year))
        #expect(chart.bars.suffix(2).map(\.number) == ["7,000", "9,000"])
        #expect(chart.bars.last?.unit == "a day" && chart.bars.last?.name == "December 2026")
        #expect(chart.detail == "than the year before")
    }

    @Test("a faster mile stands taller, and the slowest still stands")
    func mileTime() throws {
        let chart = try #require(
            rate(
                [
                    .run("2025-10-05", miles: 4, minutes: 42), .run("2026-10-05", miles: 4, minutes: 40),
                    .run("2026-12-21", miles: 4, minutes: 36),
                ], .year))
        #expect(chart.title == "Mile time" && chart.number == "9:30" && chart.unit == nil)
        #expect(chart.gained == "1:00 faster" && chart.detail == "than the year before")
        let full = chart.bars.filter { !$0.isEmpty }
        #expect(full.map(\.number) == ["10:00", "9:00"])
        #expect(full[0].share > 0 && full[0].share < full[1].share && full[1].share == 1)
        #expect(chart.lines.first?.text == "9:00")
    }

    @Test("a ride goes by its speed, and slower only gives the number before")
    func speed() throws {
        let chart = try #require(
            rate(
                [
                    .piece("stationary-bike", "2026-12-15", minutes: 60, miles: 14),
                    .piece("stationary-bike", "2026-12-21", minutes: 60, miles: 13),
                ], .week))
        #expect(chart.title == "Speed" && chart.number == "13.0 mph")
        #expect(chart.gained == nil && chart.detail == "14.0 mph last week")
        #expect(rate([.piece("spin-bike", "2026-12-21", minutes: 40)], .week) == nil)
    }

    @Test("time is averaged over the days so far, a day off counting")
    func time() throws {
        let runs = [RunSummary.piece("spin-bike", "2026-12-22", minutes: 40), .walk("2026-12-14", miles: 1)]
        let week = try #require(
            CardioChart.amount(runs, measure: .time, in: buckets(.week)))
        #expect(week.title == "Time" && week.number == "10 min" && week.unit == "a day")
        #expect(week.gained == nil && week.detail == nil)
        #expect(week.lines.map(\.text) == ["40 min", "20 min"])
        #expect(
            CardioChart.amount([.walk("2025-01-01", miles: 1)], measure: .time, in: buckets(.week))
                == nil)
    }
}
