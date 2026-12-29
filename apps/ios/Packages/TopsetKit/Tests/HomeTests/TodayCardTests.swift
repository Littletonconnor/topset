import Contracts
import DesignSystem
import Foundation
import Store
import Testing
import Training

@testable import Home

@Suite("Today card")
struct TodayCardTests {
    func slot(_ id: String) -> Prescription {
        Prescription(
            slotKey: id, exerciseID: id, sets: 3, reps: WireRange(min: 6, max: 8), target: .rpe,
            rpe: WireRange(min: 8, max: 8), restSeconds: 120)
    }

    private func set(_ load: Double?, _ reps: Int) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: nil)
    }

    @Test("the set to beat sits under the first lift with a last time, skipping timed and assisted lifts")
    func beat() {
        let day = ProgramDay(
            dayKey: "a", name: "Upper", weekday: nil,
            prescriptions: ["plank", "assisted-pull-up", "barbell-bench-press", "pull-up"].map(slot))
        let lastSets = [
            "plank": [set(nil, 1)], "assisted-pull-up": [set(40, 8)],
            "barbell-bench-press": [set(185, 8), set(195, 6)], "pull-up": [set(nil, 9)],
        ]
        let beat = TodayLineup.beat(day, lastSets: lastSets)
        #expect(beat?.exerciseID == "barbell-bench-press")
        #expect(beat?.text == "Beat \(loadText(195)) × 6")
        #expect(TodayLineup.beat(day, lastSets: [:]) == nil)
    }

    @Test("a lift that opens lighter than its last top set, for more reps, isn't there to beat it")
    func lighterDay() {
        func press(_ load: Double) -> ProgramDay {
            var press = slot("overhead-press")
            press.target = .load(lb: load)
            return ProgramDay(dayKey: "e", name: "Workout E", weekday: nil, prescriptions: [press])
        }
        let lastSets = ["overhead-press": [set(120, 5)]]
        #expect(TodayLineup.beat(press(110), lastSets: lastSets) == nil)
        #expect(TodayLineup.beat(press(120), lastSets: lastSets)?.text == "Beat \(loadText(120)) × 5")
    }

    @Test("a lift moved up by a harder one says where its weight comes from, in place of the set to beat")
    func fromHarder() {
        let day = ProgramDay(
            dayKey: "a", name: "Workout C", weekday: nil, prescriptions: ["pull-up", "push-press"].map(slot))
        let words = "From your Overhead Press, 115 × 7"
        let beat = TodayLineup.fromHarder(OpeningDay(day: day, fromHarder: ["push-press": words]))
        #expect(beat == TodayLineup.Beat(exerciseID: "push-press", text: words))
        #expect(TodayLineup.fromHarder(OpeningDay(day: day)) == nil)
    }

    @MainActor
    @Test("a day moved this week says its new date once, and what comes before it")
    func moved() throws {
        func day(_ name: String) -> ProgramDay {
            ProgramDay(dayKey: name.lowercased(), name: name, weekday: nil, prescriptions: [slot("pull-up")])
        }
        let friday = try #require(
            Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 18)))
        let change = DatedChange(
            week: 1, dayKey: "upper", name: "Upper", plannedOn: nil, kind: .moved(friday), summary: "")
        func card(next: String) -> TodayCard {
            TodayCard(
                today: .off(day: day("Upper"), change: change, next: HomeToday.Next(day: day(next), date: friday)),
                week: (1, 8), hasAI: false
            ) { _ in }
        }
        #expect(card(next: "Upper").title == "Upper on \(friday.formatted(.dateTime.weekday(.wide)))")
        #expect(card(next: "Upper").detail == nil)
        #expect(card(next: "Lower").detail?.contains("Lower") == true)
    }

    @MainActor
    @Test("a day with its lifts listed leads with the week and its length, not a count of what it lists")
    func eyebrow() {
        let day = ProgramDay(
            dayKey: "a", name: "Upper", weekday: nil, prescriptions: ["barbell-bench-press", "pull-up"].map(slot))
        let length = "~\(ShortWorkout.wholeMinutes(day)) min"
        let card = TodayCard(today: .today(day: day, week: 3), week: (3, 8), hasAI: false) { _ in }
        #expect(card.eyebrowText == "Week 3 of 8 · \(length)")
        #expect(card.detail == nil)
        let free = TodayCard(today: .today(day: day, week: 1), week: nil, hasAI: false) { _ in }
        #expect(free.eyebrowText == length)
        let next = TodayCard(today: .upNext(day: day, place: 2, of: 4), week: (3, 8), hasAI: false) { _ in }
        #expect(next.eyebrowText == "Up next · week 3 of 8 · \(length)")
        #expect(next.detail == "Day 2 of 4")
    }

    @MainActor
    @Test("once today's workout, or the week's last, is done the card is the next workout, with its lifts")
    func nextWorkout() throws {
        let day = ProgramDay(
            dayKey: "d", name: "Workout D", weekday: .tue, prescriptions: ["barbell-bench-press", "pull-up"].map(slot))
        // Tuesday 22 December 2026.
        let tuesday = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 22)))
        let next = HomeToday.Next(day: day, date: tuesday)
        let weekday = tuesday.formatted(.dateTime.weekday(.wide))
        for today in [HomeToday.done(name: "Workout C", on: .now, next: next), .weekDone(count: 4, next: next)] {
            let card = TodayCard(today: today, week: (2, 8), hasAI: false) { _ in }
            #expect(card.eyebrowText == "Next: \(weekday) · ~\(ShortWorkout.wholeMinutes(day)) min")
            #expect(card.title == "Workout D")
            #expect(card.detail == nil)
            #expect(card.showsProgramLink)
            #expect(today.lineupDay == day)
        }
    }

    @MainActor
    @Test("the workout to come is the picture, a plate for each set, or one lifter when there is only one lift to draw")
    func picture() {
        let day = ProgramDay(
            dayKey: "a", name: "Upper", weekday: nil, prescriptions: ["barbell-bench-press", "pull-up"].map(slot))
        let next = HomeToday.Next(day: day, date: .now)
        let lifts = HeaderPicture.lifts([
            WorkoutFloor.Lift("barbell-bench-press", sets: 3), WorkoutFloor.Lift("pull-up", sets: 3),
        ])
        func picture(_ today: HomeToday) -> HeaderPicture {
            TodayCard(today: today, week: nil, hasAI: false) { _ in }.picture
        }
        #expect(picture(.today(day: day, week: 1)) == lifts)
        #expect(picture(.done(name: "Lower", on: .now, next: next)) == lifts)
        #expect(picture(.rest(next: next)) == lifts)
        #expect(picture(.noProgram) == .lifter("overhead-press"))
        let one = ProgramDay(dayKey: "b", name: "Pull", weekday: nil, prescriptions: [slot("pull-up")])
        #expect(picture(.today(day: one, week: 1)) == .lifter("pull-up"))
    }

    @MainActor
    @Test("with no program and nothing to list, the workout has no card under the sky")
    func hasBody() {
        let day = ProgramDay(dayKey: "a", name: "Upper", weekday: nil, prescriptions: [slot("pull-up")])
        #expect(!TodayCard(today: .noProgram, week: nil, hasAI: false) { _ in }.hasBody)
        #expect(TodayCard(today: .today(day: day, week: 1), week: nil, hasAI: false) { _ in }.hasBody)
    }

    @MainActor
    @Test("the program's last workout has nothing after it, so the card says the day is done")
    func lastWorkout() {
        let today = HomeToday.done(name: "Workout D", on: .now, next: nil)
        let card = TodayCard(today: today, week: (8, 8), hasAI: false) { _ in }
        #expect(card.eyebrowText == "Done today · week 8 of 8")
        #expect(card.title == "Workout D")
        #expect(today.lineupDay == nil)
    }

    @Test("a set to beat, or a line over the lifts, takes one lift's room so Start stays in view")
    func lineupRoom() {
        let lifts = ["barbell-bench-press", "pull-up", "back-squat", "leg-press", "leg-extension", "seated-leg-curl"]
        func day(_ count: Int) -> ProgramDay {
            ProgramDay(dayKey: "a", name: "Upper", weekday: nil, prescriptions: lifts.prefix(count).map(slot))
        }
        let beat = TodayLineup.Beat(exerciseID: "back-squat", text: "Beat 185 × 6")
        #expect(TodayLineup.shown(of: day(6), beat: nil, under: nil) == 5)
        #expect(TodayLineup.shown(of: day(6), beat: beat, under: nil) == 4)
        #expect(TodayLineup.shown(of: day(5), beat: beat, under: nil) == 5)
        #expect(TodayLineup.shown(of: day(5), beat: nil, under: "Two sets of each lift to start.") == 4)
    }

    @Test("in a deload week the card says so and takes its length from the shorter workout")
    func deload() {
        let day = ProgramDay(
            dayKey: "a", name: "Lower", weekday: nil, prescriptions: ["back-squat", "leg-press"].map(slot))
        var shorter = day
        shorter.prescriptions = day.prescriptions.map { slot in
            var slot = slot
            slot.sets = 1
            return slot
        }
        let opening = OpeningDay(day: shorter, isDeload: true, planned: PlanDeload(weeks: [4]))
        let card = TodayCard(
            today: .today(day: day, week: 4), note: "Moved from Thursday", week: (4, 8), hasAI: false, opening: opening
        ) { _ in }
        #expect(
            card.shownNote
                == "Deload week: lighter weights, 1 set fewer. Stop at RPE 6. Moved from Thursday")
        #expect(card.eyebrowText == "Week 4 of 8 · ~\(ShortWorkout.wholeMinutes(shorter)) min")
    }
}
