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

    @Test("the first read goes back to the first step, later ones over the last weeks")
    func start() throws {
        let now = try day("2026-12-24")
        let oldest = try day("2017-03-04").addingTimeInterval(9 * 3600)
        let first = HealthService.stepsStart(last: nil, first: oldest, now: now, calendar: calendar)
        #expect(try LocalDate.string(for: #require(first)) == "2017-03-04")
        let again = HealthService.stepsStart(last: "2026-12-23", first: nil, now: now, calendar: calendar)
        #expect(try LocalDate.string(for: #require(again)) == "2026-11-19")
    }

    @Test("with no steps in Health, or none shared, there is nothing to read")
    func noSteps() throws {
        let start = HealthService.stepsStart(last: nil, first: nil, now: try day("2026-12-24"), calendar: calendar)
        #expect(start == nil)
    }

    @Test("after months away it reads on from the last day kept, so no gap is left")
    func away() throws {
        let start = HealthService.stepsStart(
            last: "2026-08-01", first: nil, now: try day("2026-12-24"), calendar: calendar)
        #expect(try LocalDate.string(for: #require(start)) == "2026-08-01")
    }
}
