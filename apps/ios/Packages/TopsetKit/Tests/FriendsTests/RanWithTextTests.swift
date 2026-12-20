import Foundation
import Testing
import Training

@testable import Contracts
@testable import Friends

@Suite("Ran with text")
struct RanWithTextTests {
    @Test("an ask names the friend and their run, and what a yes does")
    func ask() throws {
        let json = """
            {"id":"rnw_1","from_id":"ath_1","from_name":"Ana Ruiz","local_date":"2026-12-16","metres":5000,
            "seconds":1720,"match":null}
            """
        let ask = try JSONDecoder().decode(RanWithAskRecord.self, from: Data(json.utf8))
        #expect(RanWithText.ask(ask) == "Ana ran with you?")
        let now = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 12)))
        #expect(RanWithText.run(ask, unit: .kilograms, now: now) == "5 km · 28:40 · Yesterday")
        #expect(RanWithText.yesDetail(ask) == "Yes adds this run to your log.")
    }

    @Test("a friend page counts runs together this month")
    func together() {
        #expect(RanWithText.together(nil) == nil)
        #expect(
            RanWithText.together(RunsTogetherCount(runs: 2, metres: 8000), unit: .kilograms)
                == "2 runs together this month · 8 km")
    }
}
