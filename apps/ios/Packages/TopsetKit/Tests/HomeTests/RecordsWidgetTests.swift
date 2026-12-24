import Foundation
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
        #expect(VolumeWidget.verdict(volume) == .neutral("3 sets of chest to go this week"))
        #expect(
            VolumeWidget.verdict([HomeData.Volume(group: "Back", sets: 12, target: 12)]) == .up("Every muscle on track")
        )
        // The verdict reads every muscle, not only the three a medium card shows.
        let fourth = volume + [HomeData.Volume(group: "Arms", sets: 2, target: 10)]
        #expect(VolumeWidget.verdict(fourth) == .neutral("8 sets of arms to go this week"))
        #expect(
            VolumeWidget.verdict([HomeData.Volume(group: "Calves", sets: 7.5, target: 8)])
                == .neutral("1 set of calves to go this week"))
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
        // A half set still short shows as the whole sets done, so a bar never reads met early.
        #expect(VolumeBar.whole(9.5) == "9")
    }

    @MainActor
    @Test("a muscle's count says what to aim for until it gets there")
    func volumeAmount() {
        #expect(VolumeBar.amount(HomeData.Volume(group: "Arms", sets: 6, target: 16)) == "6, aim for 16")
        #expect(VolumeBar.amount(HomeData.Volume(group: "Back", sets: 12, target: 10)) == "12")
        #expect(VolumeBar.amount(HomeData.Volume(group: "Core", sets: 4, target: 0)) == "4")
    }

    @MainActor
    @Test("after its first day a record says what it is and when, with no count of others")
    func recordVerdict() {
        var data = HomeData()
        let record = HomeData.Record(
            exerciseID: "back-squat", name: "Back squat", setText: "255 × 6 @ 7",
            date: data.now.addingTimeInterval(-3 * 86_400))
        data.latestRecord = record
        #expect(
            RecordsWidget(data: data, size: .medium).verdict == .neutral("Strongest set yet · \(record.dayText)"))
        data.latestRecord = HomeData.Record(
            exerciseID: "back-squat", name: "Back squat", setText: "255 × 6 @ 7", date: data.now)
        #expect(RecordsWidget(data: data, size: .medium).verdict == .up("New best"))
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
    }
}
