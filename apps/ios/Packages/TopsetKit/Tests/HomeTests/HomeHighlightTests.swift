import Foundation
import Store
import Testing

@testable import Home

@MainActor
@Suite("Home highlights")
struct HomeHighlightTests {
    private let now = Date(timeIntervalSince1970: 1_797_400_000)

    private func data(changeLb: Double?, recordAgo days: Double?) -> HomeData {
        var data = HomeData()
        data.now = now
        data.liftRanking = ["back-squat"]
        data.lifts["back-squat"] = HomeData.Lift(
            exerciseID: "back-squat", name: "Back squat", e1rmLb: 315, changeLb: changeLb, points: [300, 305, 315],
            asOf: now)
        data.latestRecord = days.map {
            HomeData.Record(
                exerciseID: "bench-press", name: "Bench press", setText: "225 × 5",
                date: now.addingTimeInterval(-$0 * 86_400))
        }
        return data
    }

    @Test("a lift's est. max moving 2.5 lb or more is a highlight, with its line")
    func strength() {
        let found = HomeHighlight.from(data(changeLb: 10, recordAgo: nil))
        #expect(found.count == 1)
        #expect(found.first?.sentence.hasPrefix("Back squat est. max is up") == true)
        #expect(found.first?.points == [300, 305, 315])
        #expect(found.first?.route == .exercise(id: "back-squat"))
        #expect(HomeHighlight.from(data(changeLb: -5, recordAgo: nil)).first?.sentence.contains("down") == true)
    }

    @Test("noise and old records make no highlight")
    func quiet() {
        #expect(HomeHighlight.from(data(changeLb: 1, recordAgo: 9)).isEmpty)
        #expect(HomeHighlight.from(data(changeLb: nil, recordAgo: nil)).isEmpty)
    }

    @Test("a lift already on a pinned Est. max card is skipped for the next one that moved")
    func skipsPinned() {
        var both = data(changeLb: 10, recordAgo: nil)
        both.lifts["deadlift"] = HomeData.Lift(
            exerciseID: "deadlift", name: "Deadlift", e1rmLb: 405, changeLb: -10, points: [415, 405], asOf: now)
        both.liftRanking = ["back-squat", "deadlift"]
        #expect(HomeHighlight.from(both, skipping: ["back-squat"]).map(\.id) == ["strength-deadlift"])
        #expect(HomeHighlight.from(both, skipping: ["back-squat", "deadlift"]).isEmpty)
    }

    @Test("a lift far down the ranking still gets the highlight when the ones above it held")
    func deepRanking() {
        var many = data(changeLb: 0, recordAgo: nil)
        let held = ["deadlift", "barbell-bench-press", "overhead-press", "barbell-row"]
        for id in held {
            many.lifts[id] = HomeData.Lift(
                exerciseID: id, name: id, e1rmLb: 200, changeLb: 1, points: [199, 200], asOf: now)
        }
        many.lifts["romanian-deadlift"] = HomeData.Lift(
            exerciseID: "romanian-deadlift", name: "Romanian deadlift", e1rmLb: 255, changeLb: 10, points: [245, 255],
            asOf: now)
        many.liftRanking = ["back-squat"] + held + ["romanian-deadlift"]
        #expect(HomeHighlight.from(many, skipping: ["back-squat"]).map(\.id) == ["strength-romanian-deadlift"])
    }

    @Test("a record this week is a highlight")
    func record() {
        let found = HomeHighlight.from(data(changeLb: nil, recordAgo: 2))
        #expect(found.map(\.sentence) == ["New best on Bench press"])
        #expect(found.first?.route == .exercise(id: "bench-press"))
    }
}

extension HomeHighlightTests {
    @Test("your month's challenge asks one day more than the months before, and says when it is done")
    func monthChallenge() throws {
        var month = data(changeLb: nil, recordAgo: nil)
        month.months = [MonthDays(back: 0, now: now, trainedOn: [])]
        month.monthsBefore = [12, 13, 14]
        let asked = try #require(HomeHighlight.monthChallenge(month, size: .challenging))
        #expect(asked.sentence.hasPrefix("Train 14 days in "))
        #expect(asked.detail == "0 so far · 14 to go")
        #expect(HomeHighlight.monthChallenge(month, size: .stretch)?.sentence.hasPrefix("Train 16 days") == true)
        month.monthsBefore = []
        #expect(HomeHighlight.monthChallenge(month, size: .challenging) == nil)
    }
}
