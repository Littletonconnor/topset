import DesignSystem
import Foundation
import Store
import Testing
import Training

@testable import Home

@MainActor
@Suite("Home highlights")
struct HomeHighlightTests {
    private let now = Date(timeIntervalSince1970: 1_797_400_000)

    /// A lift done at each weight, two weeks apart and the last one today, at an est. max of a sixth more.
    private func lift(_ id: String, _ name: String, _ loads: [Double], trend: [Double]? = nil) -> HomeData.Lift {
        var lift = HomeData.Lift(
            exerciseID: id, name: name, e1rmLb: 0, points: [], trend: trend ?? loads.map { $0 * 7 / 6 }, asOf: now)
        let sessions = loads.enumerated().map { index, load in
            (
                id: "\(index)", date: now.addingTimeInterval(Double(index - loads.count + 1) * 14 * 86_400),
                sets: [SetInput(type: .working, loadLb: load, reps: 5, rpe: nil)]
            )
        }
        lift.read(
            ExerciseHistory(
                sessions, traits: .init(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)),
            now: now)
        return lift
    }

    /// Back squat's weights, oldest first; none for a lift with nothing yet.
    private func data(loads: [Double], recordAgo days: Double?) -> HomeData {
        var data = HomeData()
        data.now = now
        data.liftRanking = ["back-squat"]
        data.lifts["back-squat"] = lift("back-squat", "Back squat", loads)
        data.latestRecord = days.map {
            HomeData.Record(
                exerciseID: "bench-press", name: "Bench press", setText: "225 × 5",
                date: now.addingTimeInterval(-$0 * 86_400))
        }
        return data
    }

    @Test("a lift whose weight moved is a highlight, its number and gain the ones its row in History shows")
    func strength() throws {
        let up = data(loads: [260, 260, 260, 265, 280, 285], recordAgo: nil)
        let gain = try #require(up.lifts["back-squat"]?.gain)
        let found = HomeHighlight.from(up)
        #expect(found.count == 1)
        #expect(found.first?.label == "Back squat")
        #expect(found.first?.figure == .init("Up 25", WeightUnit.current.symbol))
        #expect(gain.gained == "25 lb")
        #expect(found.first?.picture == .lift("back-squat", points: [260, 260, 260, 265, 280, 285]))
        #expect(found.first?.detail == "Since \(gain.from), now 285 lb")
        #expect(found.first?.route == .exercise(id: "back-squat"))
        #expect(
            HomeHighlight.from(data(loads: [320, 320, 320, 290, 290, 290], recordAgo: nil)).first?.figure
                == .init("Down 30", WeightUnit.current.symbol))
    }

    @Test("a weight within 4% is flat, as on the lift's page, and old records are old news")
    func quiet() {
        #expect(HomeHighlight.from(data(loads: [300, 300, 300, 305, 310], recordAgo: 9)).isEmpty)
        #expect(HomeHighlight.from(data(loads: [], recordAgo: nil)).isEmpty)
    }

    @Test("fewer pounds for more reps isn't news of a lift going down")
    func moreReps() {
        var data = data(loads: [300, 300, 300, 270, 270, 270], recordAgo: nil)
        #expect(HomeHighlight.from(data).count == 1)
        data.lifts["back-squat"]?.trend = [345, 350]
        #expect(HomeHighlight.from(data).isEmpty)
    }

    @Test("a lift already named by a look back is skipped for the next one that moved")
    func skips() {
        var both = data(loads: [300, 300, 300, 330], recordAgo: nil)
        both.lifts["deadlift"] = lift("deadlift", "Deadlift", [400, 400, 400, 430])
        both.liftRanking = ["back-squat", "deadlift"]
        #expect(HomeHighlight.from(both, skipping: ["back-squat"]).map(\.id) == ["strength-deadlift"])
        #expect(HomeHighlight.from(both, skipping: ["back-squat", "deadlift"]).isEmpty)
    }

    @Test("a lift far down the ranking still gets the highlight when the ones above it held")
    func deepRanking() {
        var many = data(loads: [315, 315], recordAgo: nil)
        let held = ["deadlift", "barbell-bench-press", "overhead-press", "barbell-row"]
        for id in held { many.lifts[id] = lift(id, id, [200, 200]) }
        many.lifts["romanian-deadlift"] = lift("romanian-deadlift", "Romanian deadlift", [240, 255])
        many.liftRanking = ["back-squat"] + held + ["romanian-deadlift"]
        #expect(HomeHighlight.from(many, skipping: ["back-squat"]).map(\.id) == ["strength-romanian-deadlift"])
    }

    @Test("a record this week is a highlight")
    func record() {
        let found = HomeHighlight.from(data(loads: [], recordAgo: 2))
        #expect(found.map(\.label) == ["New best · Bench press"])
        #expect(found.first?.figure == .init("225 × 5"))
        #expect(found.first?.isToday == false)
        #expect(HomeHighlight.from(data(loads: [], recordAgo: 0)).first?.label == "New best today")
        #expect(found.first?.route == .exercise(id: "bench-press"))
        #expect(found.first?.isRecord == true)
    }

    @Test("a lift going up isn't praised beside its own new best, though one going down still shows")
    func onePraise() {
        var up = data(loads: [300, 300, 300, 330], recordAgo: nil)
        up.latestRecord = HomeData.Record(
            exerciseID: "back-squat", name: "Back squat", setText: "255 × 6", date: now.addingTimeInterval(-86_400))
        #expect(HomeHighlight.from(up).map(\.isRecord) == [true])
        up.lifts["back-squat"] = lift("back-squat", "Back squat", [320, 320, 320, 290, 290, 290])
        #expect(HomeHighlight.from(up).first?.id == "strength-back-squat")
    }
}

extension HomeHighlightTests {
    @Test("your month's challenge asks one day more than the months before, and says when it is done")
    func monthChallenge() throws {
        var month = data(loads: [], recordAgo: nil)
        month.months = [MonthDays(back: 0, now: now, trainedOn: [])]
        month.monthsBefore = [12, 13, 14]
        let asked = try #require(HomeHighlight.monthChallenge(month, size: .challenging))
        #expect(asked.label.hasSuffix(" challenge"))
        #expect(asked.figure == .init("0", "of 14 days"))
        #expect(asked.detail == "14 to go")
        #expect(asked.route == .calendar)
        #expect(HomeHighlight.reachedDetail(done: 9, target: 8) == "Done, 1 past your goal")
        #expect(HomeHighlight.reachedDetail(done: 8, target: 8) == "Done, right on your goal")
        #expect(HomeHighlight.monthChallenge(month, size: .stretch)?.figure == .init("0", "of 16 days"))
        month.monthsBefore = []
        #expect(HomeHighlight.monthChallenge(month, size: .challenging) == nil)
    }

    @Test("a recap waits until it is opened, then the next one takes its place")
    func recap() {
        let start = DateComponents(calendar: .iso, year: 2026, month: 12, day: 1).date ?? .now
        let offers = RecapOffer.offers(
            now: DateComponents(calendar: .iso, year: 2027, month: 1, day: 2).date ?? .now,
            trainedOn: ["2026-11-03", "2026-12-04"])
        var data = HomeData()
        let december = MonthDays(back: 1, now: start.addingTimeInterval(32 * 86_400), trainedOn: ["2026-12-04"])
        data.months = [december, MonthDays(back: 0, now: start.addingTimeInterval(32 * 86_400), trainedOn: [])]
        let year = HomeHighlight.recap(offers, in: data, opened: "")
        #expect(year?.label == "Your 2026 recap")
        #expect(year?.figure == .init("2", "days trained"))
        let month = HomeHighlight.recap(offers, in: data, opened: "2026")
        #expect(month?.label == "Your December recap")
        #expect(month?.figure == .init("1", "day trained"))
        #expect(month?.picture == .month(december))
        #expect(month?.route == .recap(.month(start)))
        #expect(HomeHighlight.recap(offers, in: data, opened: "2026,2026-12") == nil)
    }

    @Test("a new lifter's first month leads with its lift until it is opened")
    func firstMonth() throws {
        let days = (0..<8).map { _ in "2026-11-30" }
        let span = try #require(FirstMonth.Span(days))
        let month = FirstMonth(span: span, workoutDays: days, lifts: [])
        let found = HomeHighlight.firstMonth(month, opened: "2026-11")
        #expect(found?.label == "Your first month")
        #expect(found?.figure == .init("8", "workouts"))
        #expect(found?.route == .firstMonth)
        #expect(HomeHighlight.firstMonth(month, opened: "2026-11,first-month") == nil)
        #expect(HomeHighlight.firstMonth(nil, opened: "") == nil)
    }
}
