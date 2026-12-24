import Contracts
import Foundation
import Store
import Testing
import Training

@testable import Home

@Suite("Sessions behind a finding")
struct InsightSessionsTests {
    private let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    /// Noon on Dec 1 2026 plus `offset` days, so the local date is the same everywhere tests run.
    private func day(_ offset: Int) -> Date {
        var parts = DateComponents(year: 2026, month: 12, day: 1 + offset, hour: 12)
        parts.calendar = .current
        return parts.date ?? .now
    }

    private var history: ExerciseHistory {
        ExerciseHistory(
            (0..<12).map { ("w\($0)", day($0), [SetInput(type: .working, loadLb: 185, reps: 5, rpe: 8)]) },
            traits: traits)
    }

    private func period(from: String, to: String) throws -> InsightFigureRecord.Period {
        let json = #"{"label":"This program","from":"\#(from)","to":"\#(to)"}"#
        return try JSONDecoder().decode(InsightFigureRecord.Period.self, from: Data(json.utf8))
    }

    @Test("keeps the period's sessions, newest first, both ends included")
    func inPeriod() throws {
        let picked = InsightSessions.pick(history.sessions, in: try period(from: "2026-12-03", to: "2026-12-05"))
        #expect(picked.map(\.id) == ["w4", "w3", "w2"])
    }

    @Test("caps the list, and without a period shows the latest")
    func capped() {
        #expect(InsightSessions.pick(history.sessions, in: nil, limit: 3).map(\.id) == ["w11", "w10", "w9"])
        #expect(InsightSessions.pick(history.sessions, in: nil).count == 8)
    }

    @Test("a period with no sessions shows none")
    func empty() throws {
        #expect(InsightSessions.pick(history.sessions, in: try period(from: "2026-11-01", to: "2026-11-20")).isEmpty)
    }
}
