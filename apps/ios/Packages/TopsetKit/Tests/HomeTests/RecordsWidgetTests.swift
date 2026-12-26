import Contracts
import Foundation
import Store
import Testing
import Training

@testable import Home

@Suite("Records widget")
struct RecordsWidgetTests {
    @Test("a small widget shows load and reps without the RPE")
    func dropsRPE() {
        #expect(RecordsWidget.loadAndReps("65 × 11 @ 8") == "65 × 11")
        #expect(RecordsWidget.loadAndReps("BW × 12") == "BW × 12")
        #expect(RecordsWidget.loadAndReps("65 × 11, 2 left") == "65 × 11")
    }

    @MainActor
    @Test("sets per muscle name the muscle furthest behind, or say every muscle is on track")
    func volumeVerdict() {
        let volume = [
            HomeData.Volume(group: "Back", sets: 12, target: 12), HomeData.Volume(group: "Chest", sets: 7, target: 10),
            HomeData.Volume(group: "Legs", sets: 8, target: 10),
        ]
        #expect(VolumeWidget.verdict(volume) == .neutral("Chest needs 3 more"))
        #expect(
            VolumeWidget.verdict([HomeData.Volume(group: "Back", sets: 12, target: 12)]) == .up("Every muscle on track")
        )
        // The verdict reads every muscle, not only the three a medium card shows.
        let fourth = volume + [HomeData.Volume(group: "Arms", sets: 2, target: 10)]
        #expect(VolumeWidget.verdict(fourth) == .neutral("Arms need 8 more"))
        #expect(
            VolumeWidget.verdict([HomeData.Volume(group: "Calves", sets: 7.5, target: 8)])
                == .neutral("Calves need 1 more"))
        #expect(VolumeWidget.verdict([]) == nil)
        // Before the week's first workout the card shows last week, and says what to add this one, 2 sets at most.
        #expect(VolumeWidget.verdict(volume, isLastWeek: true) == .neutral("Add 2 sets of chest this week"))
        #expect(
            VolumeWidget.verdict([HomeData.Volume(group: "Back", sets: 12, target: 12)], isLastWeek: true)
                == .up("Every muscle got enough"))
        // Strength needs fewer sets, so its card names the range and asks for nothing, as the fit check does.
        #expect(VolumeWidget.verdict(volume, isStrength: true) == .neutral("Chest under the range for growth"))
        #expect(VolumeWidget.verdict(volume, isDeload: true) == .neutral("Deload week: fewer sets on purpose"))
    }

    @MainActor
    @Test("muscles are listed furthest behind first")
    func volumeRows() {
        let volume = [
            HomeData.Volume(group: "Back", sets: 12, target: 10), HomeData.Volume(group: "Chest", sets: 7, target: 10),
            HomeData.Volume(group: "Legs", sets: 4, target: 10), HomeData.Volume(group: "Arms", sets: 2, target: 16),
        ]
        #expect(HomeData.behindFirst(volume).map(\.group) == ["Arms", "Legs", "Chest", "Back"])
        // A half set still short shows as the whole sets done, so a sleeve never reads full early.
        #expect(VolumeRow.whole(9.5) == "9")
    }

    @MainActor
    @Test("a muscle's count says how many it needs until it gets there")
    func volumeAmount() {
        #expect(VolumeRow.amount(HomeData.Volume(group: "Arms", sets: 6, target: 16)) == "6 of 16")
        #expect(VolumeRow.amount(HomeData.Volume(group: "Back", sets: 12, target: 10)) == "12")
        #expect(VolumeRow.amount(HomeData.Volume(group: "Core", sets: 4, target: 0)) == "4")
    }

    @MainActor
    @Test("a record is news on its day, and says how much it went up after")
    func recordVerdict() {
        var data = HomeData()
        let record = HomeData.Record(
            exerciseID: "back-squat", name: "Back squat", setText: "255 × 6 @ 7",
            date: data.now.addingTimeInterval(-3 * 86_400))
        data.latestRecord = record
        #expect(RecordsWidget(data: data).label == "New best · Back squat")
        #expect(RecordsWidget(data: data).detail == "On \(record.dayText)")
        let since = data.now.addingTimeInterval(-30 * 86_400)
        data.latestRecord?.gain = HomeData.Gain(pounds: 10, since: since)
        let day = since.formatted(.dateTime.month(.abbreviated).day())
        #expect(RecordsWidget(data: data).detail == "\(loadLabel(10)) up since \(day)")
        data.latestRecord = HomeData.Record(
            exerciseID: "back-squat", name: "Back squat", setText: "255 × 6 @ 7", date: data.now)
        #expect(RecordsWidget(data: data).label == "New best today")
        #expect(RecordsWidget(data: data).detail == "Back squat")
    }

    @MainActor
    @Test("body weight says which way and since when, never a bare minus sign")
    func bodyweightVerdict() throws {
        let since = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 28)))
        let down = try #require(BodyweightWidget.verdict([184, 183, 181.9], since: since))
        #expect(down.tone == .neutral)
        #expect(down.words.hasPrefix("Down "))
        #expect(down.words.contains("since"))
        #expect(!down.words.contains("−"))
        #expect(BodyweightWidget.verdict([184, 184.2, 184.5], since: nil) == .neutral("Steady"))
        #expect(BodyweightWidget.verdict([184, 183], since: since) == nil)
    }

    @MainActor
    @Test("a goal names its target in the lifter's unit and says what to log before there is a number")
    func goal() {
        let lift = GoalProgress(
            id: "g", name: "Deadlift", isBodyweight: false, currentLb: nil, targetLb: 315, reached: false)
        #expect(GoalWidget.title(lift) == "Deadlift \(loadLabel(315, whole: true))")
        #expect(GoalWidget.verdict(lift) == .neutral("Log a heavy set to see how far"))
        let weight = GoalProgress(
            id: "b", name: "Bodyweight", isBodyweight: true, currentLb: nil, targetLb: 185, reached: false)
        #expect(GoalWidget.verdict(weight) == .neutral("Weigh in to see how far"))
        let reached = GoalProgress(
            id: "r", name: "Squat", isBodyweight: false, currentLb: 320, targetLb: 315, reached: true)
        #expect(GoalWidget.verdict(reached) == .up("Reached"))
        #expect(GoalWidget.label(reached) == "Goal reached" && GoalWidget.detail(reached) == "Squat")
    }

    @MainActor
    @Test("a goal says how far it has come since it was set, and a body weight goal counts down as well as up")
    func goalChange() {
        let set = Date(timeIntervalSince1970: 1_790_000_000)
        func point(_ days: Double, _ pounds: Double) -> GoalProgress.Point {
            .init(date: set.addingTimeInterval(days * 86_400), pounds: pounds)
        }
        // From where the lift stood when the goal was set, not from the oldest number.
        let line = [point(-20, 400), point(-2, 430), point(10, 440), point(30, 455)]
        #expect(GoalProgress.change(line, since: set) == .init(pounds: 25, since: line[1].date))
        #expect(GoalProgress.change([point(3, 430)], since: set) == nil)
        var cut = GoalProgress(
            id: "b", name: "Body weight", isBodyweight: true, currentLb: 190, targetLb: 180, reached: false)
        #expect(GoalWidget.verdict(cut) == .neutral("\(loadLabel(10, whole: true)) to go"))
        cut.change = .init(pounds: -5, since: set)
        #expect(GoalWidget.detail(cut)?.hasPrefix("Down \(loadLabel(5, whole: true)) since") == true)
    }

    @MainActor
    @Test("a program says what is left this week, and counts every workout once it is done")
    func program() {
        var program = HomeData.Program(name: "Upper Lower", week: 3, weeks: 8)
        program.planned = 4
        program.done = [4, 4, 2, 0, 0, 0, 0, 0]
        program.leftThisWeek = 2
        #expect(ProgramWidget.detail(program) == "2 workouts left this week")
        program.leftThisWeek = 0
        #expect(ProgramWidget.detail(program) == "Every workout done this week")
        var finished = HomeData.Program(name: "Upper Lower", week: 8, weeks: 8)
        finished.planned = 4
        finished.done = [4, 4, 4, 3, 4, 4, 4, 4]
        finished.leftThisWeek = 0
        #expect(finished.isDone)
        #expect(ProgramWidget.detail(finished) == "31 of 32 workouts")
    }

    @Test("a week of sleep keeps a place for a night not recorded, and names the newest when it isn't last night's")
    func sleepWeek() throws {
        let now = Date.now
        func morning(_ back: Int) -> String { LocalDate.string(for: now.addingTimeInterval(-Double(back) * 86_400)) }
        let nights = [(MetricKind.sleepMin, 400.0, morning(1)), (.sleepMin, 420, morning(3))].map {
            (kind: $0.0, value: $0.1, localDate: $0.2)
        }
        let week = try #require(HomeData.sleepWeek(nights, now: now))
        #expect(week.nights == [nil, nil, nil, 420, nil, 400, nil])
        #expect(week.latest == 400 && week.latestDay != nil && week.usual == nil)
        #expect(HomeData.sleepWeek([], now: now) == nil)
    }
}
