import Contracts
import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Cardio: the same page for every kind")
struct CardioPageTests {
    /// Thursday, Dec 24, 2026.
    private let now = CardioSamples.now

    private func page(
        _ runs: [RunSummary], steps: [String: Int] = [:], kind: CardioGroup? = nil
    ) -> CardioPage {
        CardioPage(runs.sorted { $0.startedAt > $1.startedAt }, steps: steps, kind: kind, unit: .mi, now: now)
    }

    @Test("a lifter who only walks has the page of walks from the start")
    func onlyKind() throws {
        let page = page([.walk("2026-12-21", miles: 1.12), .walk("2026-12-23", miles: 2.42)])
        #expect(page.kind == .walks)
        let week = try #require(page.trends[.week])
        #expect(week.headline?.number == "3.54" && week.headline?.unit == "mi")
        #expect(week.charts.map(\.title) == ["Mile time", "Distance"])
        #expect(week.kinds.isEmpty)
        #expect(page.listTitle == "This week")
        #expect(page.days.map(\.value) == ["2.42 mi", "1.12 mi"])
        #expect(page.more == nil)
    }

    @Test("several kinds add up in time, each leading to its own, most time first")
    func together() throws {
        let page = page([
            .run("2026-12-21", miles: 4, minutes: 37), .piece("spin-bike", "2026-12-22", minutes: 40),
            .piece("stationary-bike", "2026-12-23", minutes: 40, miles: 9), .walk("2026-12-05", miles: 2),
            .run("2026-12-12", miles: 5),
        ])
        #expect(page.kind == nil)
        let week = try #require(page.trends[.week])
        #expect(week.headline?.number == "117" && week.headline?.unit == "min")
        #expect(week.charts.map(\.title) == ["Run mile time", "Time"])
        #expect(week.kinds.map(\.kind) == [.rides, .runs, .walks])
        #expect(week.kinds.map(\.value) == ["1 h 20 min", "37 min", nil])
        #expect(week.kinds.map(\.detail) == ["2 this week", "1 this week", "Sat, Dec 5"])
        // The same rows over a longer span.
        let month = try #require(page.trends[.month])
        #expect(month.kinds.map(\.detail) == ["2 rides", "2 runs", "1 walk"])
        #expect(page.shown == 3)
        #expect(page.more == "All workouts")
        #expect(page.figures.isEmpty)
    }

    @Test("a kind asked for holds only its own, a rower's on a page apart")
    func asked() {
        let all: [RunSummary] = [
            .run("2026-12-21", miles: 4), .piece("rowing-machine", "2026-12-22", minutes: 9, miles: 1.24),
        ]
        #expect(page(all, kind: .runs).runs.map(\.exerciseID) == ["outdoor-run"])
        #expect(page(all, kind: .of("rowing-machine")).trends[.week]?.headline?.unit == "m")
        #expect(page(all, kind: .walks).trends[.week]?.headline == nil)
    }

    @Test("steps have a chart with or without cardio, and none on a kind's own page")
    func steps() {
        let steps = ["2026-12-22": 9000, "2026-12-23": 8000]
        #expect(page([], steps: steps).trends[.week]?.charts.map(\.title) == ["Steps"])
        #expect(page([.walk("2026-12-21", miles: 1)], steps: steps).trends[.week]?.charts.first?.title == "Steps")
        let walks: [RunSummary] = [.walk("2026-12-21", miles: 1), .walk("2026-12-22", miles: 1)]
        #expect(page(walks, steps: steps, kind: .walks).trends[.week]?.charts.first?.title == "Mile time")
        #expect(page([]).trends.values.allSatisfy { $0.charts.isEmpty && $0.headline == nil })
    }

    @Test("one workout has its headline and no charts, which would only repeat it")
    func first() {
        let week = page([.walk("2026-12-21", miles: 1)]).trends[.week]
        #expect(week?.headline != nil)
        #expect(week?.charts.isEmpty == true)
    }

    @Test("a long list shows the latest and leads to the rest")
    func latest() {
        let page = page((1...20).map { .run(String(format: "2026-12-%02d", $0), miles: 3) })
        #expect(page.shown == CardioPage.latest)
        #expect(page.listTitle == "Latest")
        #expect(page.more == "All 20 runs")
    }
}

/// Runs, walks and rides for the cardio tests.
enum CardioSamples {
    /// Noon on Thursday, Dec 24, 2026.
    static var now: Date { (LocalDate.date(from: "2026-12-24") ?? .now).addingTimeInterval(43_200) }
}

extension RunSummary {
    static func piece(_ id: String, _ day: String, minutes: Double?, miles: Double = 0) -> RunSummary {
        RunSummary(
            workoutID: day + id, exerciseID: id, name: "", localDate: day,
            startedAt: (LocalDate.date(from: day) ?? .distantPast).addingTimeInterval(28_800),
            metres: miles * RunUnit.mi.metres, seconds: minutes.map { $0 * 60 }, detail: nil, source: nil)
    }

    /// - Parameter bpm: its average heart rate, 12 under its highest.
    static func run(_ day: String, miles: Double, minutes: Double? = 30, bpm: Int? = nil) -> RunSummary {
        var run = piece(RunExercises.outdoor, day, minutes: minutes, miles: miles)
        run.detail = bpm.map { RunDetailRecord(avgBpm: $0, maxBpm: $0 + 12, elevationGainM: nil, splits: []) }
        return run
    }

    static func walk(_ day: String, miles: Double, minutes: Double? = 30) -> RunSummary {
        piece(RunExercises.walk, day, minutes: minutes, miles: miles)
    }
}
