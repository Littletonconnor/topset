import Foundation
import Testing

@testable import AppFeature

@MainActor
@Suite("When crash reporting starts")
struct ReportingStartTests {
    private final class Count { var starts = 0 }

    private func phone() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "reporting-start-\(UUID().uuidString)"))
    }

    private func start(on phone: UserDefaults, _ count: Count) -> ReportingStart {
        ReportingStart(defaults: phone) { count.starts += 1 }
    }

    @Test("the first launch of all reports from its first line, and only once")
    func first() throws {
        let count = Count()
        let reporting = start(on: try phone(), count)
        reporting.launch()
        #expect(count.starts == 1)
        reporting.launched()
        #expect(count.starts == 1)
    }

    @Test("after a launch that got through, the next one is over before reporting starts")
    func steady() throws {
        let phone = try phone()
        start(on: phone, Count()).launched()
        let count = Count()
        let reporting = start(on: phone, count)
        reporting.launch()
        #expect(count.starts == 0)
        reporting.launched()
        #expect(count.starts == 1)
    }

    @Test("a launch cut short makes the next one report from its first line")
    func cutShort() throws {
        let phone = try phone()
        start(on: phone, Count()).launched()
        start(on: phone, Count()).launch()
        let count = Count()
        start(on: phone, count).launch()
        #expect(count.starts == 1)
    }
}
