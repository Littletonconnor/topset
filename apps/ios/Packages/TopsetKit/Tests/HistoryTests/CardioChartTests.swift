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

    @Test("a bar's number stands clear of the taller bars beside it, and inside the chart's edge")
    func numberClearsBars() throws {
        // Ten days: the last is low, the one three before it the tallest.
        let shares = [0.9, 0.2, 0.5, 0.2, 0.3, 0.4, 1, 0.6, 0.7, 0.1]
        let chart = CardioChart(
            title: "Steps", number: "", unit: nil, gained: nil, detail: nil,
            bars: shares.enumerated().map { .init(id: "\($0)", share: $1, number: "", name: "", label: nil) },
            marked: nil)
        func top(_ index: Int, width: Double) -> Double { chart.top(over: chart.bars[index], width: width) }
        #expect(top(9, width: 0.05) == 0.1, "a narrow number stands on its own bar")
        #expect(top(9, width: 0.25) == 0.7, "kept inside the edge, it reaches the two before")
        #expect(top(9, width: 0.35) == 1)
        #expect(top(4, width: 0.2) == 0.4 && top(4, width: 0.05) == 0.3)
        #expect(top(6, width: 0.35) == 1, "over the tallest it never moves")
        #expect(top(1, width: 2) == 1, "wider than the chart, it clears every bar")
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
        #expect(chart.unit == "a day" && chart.bars.last?.name == "December 2026")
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
        #expect(chart.isDrawn)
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

    private func amount(
        _ runs: [RunSummary], _ span: CardioSpan = .week, now: Date = CardioSamples.now
    ) -> CardioChart? {
        let runs = runs.sorted { $0.startedAt > $1.startedAt }
        let buckets = CardioBuckets(
            span, today: LocalDate.string(for: now), first: runs.last?.localDate ?? today)
        return CardioChart.amount(runs, measure: .time, in: buckets, now: now)
    }

    @Test("time adds up over the span, against last week up to the same day")
    func time() throws {
        let runs: [RunSummary] = [
            .piece("spin-bike", "2026-12-22", minutes: 40), .piece("spin-bike", "2026-12-23", minutes: 50),
            .walk("2026-12-14", miles: 1),
        ]
        let week = try #require(amount(runs))
        #expect(week.title == "Time" && week.number == "1 h 30 min" && week.unit == nil)
        #expect(week.gained == "1 h more" && week.detail == "than by Thursday last week")
        #expect(week.isDrawn && week.bars.first { $0.id == week.marked }?.number == "50 min")
        #expect(amount([.walk("2025-01-01", miles: 1)]) == nil)
    }

    @Test("a week just begun isn't a bad one, and on its Sunday all of last week counts")
    func soFar() {
        // Thursday: last week's Saturday is still to come in this one.
        let late: [RunSummary] = [.run("2026-12-21", miles: 3), .run("2026-12-19", miles: 9, minutes: 90)]
        #expect(amount(late)?.detail == nil)
        #expect(amount(late, now: CardioSamples.now.addingTimeInterval(3 * 86_400))?.detail == "1 h 30 min last week")
        let less: [RunSummary] = [.run("2026-12-21", miles: 3), .run("2026-12-15", miles: 3, minutes: 45)]
        #expect(amount(less)?.gained == nil && amount(less)?.detail == "45 min by Thursday last week")
    }

    @Test("all of it says since when, and one day alone is a number with no bars")
    func rest() {
        #expect(amount([.run("2026-03-02", miles: 3)], .all)?.detail == "Since Mar 2026")
        #expect(amount([.run("2026-12-21", miles: 3)])?.isDrawn == false)
    }
}
