import Testing
import Training

@testable import Home

@Suite("Readiness text")
struct ReadinessTextTests {
    /// `days` days of steady HRV, resting HR and sleep before 11 Dec, then
    /// today's values.
    private func score(days: Int, hrv: Double, restingHR: Double = 55, sleep: Double = 450) -> ReadinessResult {
        var inputs: [MetricInput] = []
        for offset in 1...max(days, 1) where days > 0 {
            let day = LocalDay.adding(-offset, to: "2026-12-11")
            let wobble = Double(offset % 3)
            inputs += [
                MetricInput(type: "hrv_ms", value: 50 + wobble, localDate: day),
                MetricInput(type: "resting_hr_bpm", value: 55 + wobble, localDate: day),
                MetricInput(type: "sleep_min", value: 450 + wobble, localDate: day),
            ]
        }
        inputs += [
            MetricInput(type: "hrv_ms", value: hrv, localDate: "2026-12-11"),
            MetricInput(type: "resting_hr_bpm", value: restingHR, localDate: "2026-12-11"),
            MetricInput(type: "sleep_min", value: sleep, localDate: "2026-12-11"),
        ]
        return Readiness.score(inputs, on: "2026-12-11")
    }

    @Test("names what pulled the score down")
    func down() {
        let text = ReadinessText(score(days: 20, hrv: 40))
        #expect(text.title != "Recovered")
        #expect(text.detail.hasPrefix("HRV "))
        #expect(text.detail.contains("% under baseline"))
    }

    @Test("says when everything sits near baseline")
    func neutral() {
        let text = ReadinessText(score(days: 20, hrv: 51, restingHR: 56, sleep: 451))
        #expect(text.title == "Recovered")
        #expect(text.detail == "Everything near baseline.")
    }

    @Test("counts the days until readiness starts")
    func tooFewDays() {
        #expect(ReadinessText(score(days: 6, hrv: 50)).detail == "Starts after 14 days of Health data: 6 so far.")
    }
}
