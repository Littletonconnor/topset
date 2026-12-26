import Contracts
import Foundation
import Testing

@testable import Home

@Suite("A finding's card in Your progress")
struct FindingCardTests {
    /// Noon on Monday Dec 21 2026 plus `offset` days, local time.
    private func day(_ offset: Int) -> Date {
        var parts = DateComponents(year: 2026, month: 12, day: 21 + offset, hour: 12)
        parts.calendar = .current
        return parts.date ?? .now
    }

    static func record(
        metric: String = "hard_sets", detail: String? = nil, series: [Double],
        action: String? = nil
    ) throws -> InsightRecord {
        let actionJSON = action.map { #"{"kind":"\#($0)","label":"Ask Claude"}"# } ?? "null"
        let detailJSON = detail.map { "\"\($0)\"" } ?? "null"
        let points = series.enumerated().map { #"{"date":"2026-11-\#(10 + $0.offset)","value":\#($0.element)}"# }
        let json = """
            {"id":"ins_01JFAKE0000000000000000000","connection_id":"con_01JFAKE0000000000000000000",
             "author":"Claude","template":"trend","kind":"your_numbers","topic":{"kind":"muscle_group","id":"hamstrings"},
             "lifecycle":{"kind":"persistent"},"headline":"Hamstrings fell to 2 sets last week","body":null,
             "figures":[{"metric":"\(metric)","label":"Sets per muscle · Hamstrings",
               "period":{"label":"Last week","from":"2026-12-14","to":"2026-12-20"},"value":2.5,"display":"2 sets",
               "detail":\(detailJSON),
               "series":[\(points.joined(separator: ","))]}],
             "action":\(actionJSON),"question":null,"status":"active","pinned":false,
             "created_at":"2026-12-21T12:00:00Z","updated_at":"2026-12-21T12:00:00Z"}
            """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(InsightRecord.self, from: Data(json.utf8))
    }

    @Test("says when in a word: today, yesterday, a weekday this week, then the date")
    func when() {
        #expect(FindingByline.when(day(0), now: day(0)) == "today")
        #expect(FindingByline.when(day(-1), now: day(0)) == "yesterday")
        #expect(FindingByline.when(day(-2), now: day(0)) == day(-2).formatted(.dateTime.weekday(.wide)))
        #expect(FindingByline.when(day(-9), now: day(0)) == day(-9).formatted(.dateTime.month(.abbreviated).day()))
    }

    @Test("a muscle's sets fill a sleeve up to the fewest it needs, a half set still short left out")
    func sets() throws {
        let short = try Self.record(detail: "Target 10–20", series: [])
        #expect(FindingCard.picture(short) == .sets(muscle: "Hamstrings", done: 2, target: 10))
        #expect(FindingCard.picture(try Self.record(series: [])) == nil)
    }

    @Test("a lift's est. max draws its dots; a finding with no series draws nothing")
    func dotsOrNothing() throws {
        #expect(FindingCard.picture(try Self.record(metric: "e1rm", series: [300, 310])) == .dots([300, 310]))
        #expect(FindingCard.picture(try Self.record(metric: "e1rm", series: [300])) == nil)
    }

    @Test("the chart on the finding's screen draws the first figure that has a line")
    func chartFigure() throws {
        #expect(InsightChartFigure.pick(try Self.record(series: [1, 2]).figures)?.metric == "hard_sets")
        #expect(InsightChartFigure.pick(try Self.record(series: [2]).figures) == nil)
    }

    @Test("an action that only asks the AI shows once, as the Ask button")
    func oneAsk() throws {
        let asking = try Self.record(series: [], action: "ask_ai")
        #expect(InsightButtons.ownAction(asking) == nil)
        #expect(InsightButtons.askAction(asking)?.kind == "ask_ai")
        #expect(InsightButtons.showsAsk(asking, canAsk: true))
        #expect(InsightButtons.showsAsk(asking, canAsk: false))
    }

    @Test("an action that does something else keeps its own button beside Ask")
    func ownAndAsk() throws {
        let review = try Self.record(series: [], action: "review_proposal")
        #expect(InsightButtons.ownAction(review)?.kind == "review_proposal")
        #expect(InsightButtons.askAction(review) == nil)
        #expect(InsightButtons.showsAsk(review, canAsk: true))
        #expect(!InsightButtons.showsAsk(review, canAsk: false))
    }
}
