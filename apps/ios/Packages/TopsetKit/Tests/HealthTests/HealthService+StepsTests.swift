import Foundation
import HealthKit
import Store
import Testing

@testable import Health

@Suite("Steps from Apple Health")
struct HealthStepsTests {
    private let calendar = Calendar.current

    private func day(_ text: String) throws -> Date { try #require(LocalDate.date(from: text)) }

    @Test("Health's sheet lists steps, and new workouts don't wait for them")
    @MainActor
    func asks() {
        #expect(HealthService.readTypes.contains(HKQuantityType(.stepCount)))
        #expect(!HealthService.runReadTypes.contains(HKQuantityType(.stepCount)))
    }

    @Test("the first read goes back to the start, later ones over the last weeks")
    func start() throws {
        let now = try day("2026-12-24")
        let first = HealthService.stepsStart(last: nil, now: now, calendar: calendar)
        #expect(calendar.component(.year, from: first) == 2014)
        let again = HealthService.stepsStart(last: "2026-12-23", now: now, calendar: calendar)
        #expect(LocalDate.string(for: again) == "2026-11-19")
    }

    @Test("after months away it reads on from the last day kept, so no gap is left")
    func away() throws {
        let start = HealthService.stepsStart(last: "2026-08-01", now: try day("2026-12-24"), calendar: calendar)
        #expect(LocalDate.string(for: start) == "2026-08-01")
    }
}
