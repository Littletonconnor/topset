import Contracts
import Foundation
import Store
import Testing
import Training

@testable import Programs

@Suite("Ask your AI topics")
struct AskTopicTests {
    private let date = Date(timeIntervalSince1970: 1_797_000_000)

    private let ask = ProgramAsk(goal: .muscle, experience: .intermediate, weekdays: [.mon, .tue])

    @Test("a new program asks for one with the lifter's own week, session and goal")
    func newProgram() {
        let ask = ProgramAsk(
            goal: .muscle, experience: .advanced, weekdays: [.fri, .mon, .tue, .thu], sessionMinutes: 75,
            goalNote: "bigger shoulders")
        let prompt = AskTopic.newProgram.prompt(ask)
        #expect(prompt.contains("to build muscle: 4 days a week on Monday, Tuesday, Thursday and Friday"))
        #expect(prompt.contains("75 minutes a workout at most"))
        #expect(prompt.contains("In my words: \"bigger shoulders\"."))
        #expect(prompt.contains("Start each muscle near 12 (I'm an advanced lifter)"))
        #expect(!prompt.contains("4–6 reps"))
        #expect(prompt.hasSuffix("Anything else: "))
        #expect(prompt.count < 2_000)
    }

    @Test("a new program names every weekly range the review checks")
    func newProgramRanges() {
        let prompt = AskTopic.newProgram.prompt(ask)
        #expect(prompt.contains("Chest, back, quads and hamstrings 10–20 each."))
        #expect(prompt.contains("Shoulders 16–52"))
        #expect(prompt.contains("Arms 16–36"))
        #expect(prompt.contains("Calves 8–16."))
        #expect(prompt.contains("validate_program"))
    }

    @Test("Your block shapes the prompt: muscles to bring up, length and a fresh start")
    func newProgramBlock() {
        let block = BlockChoices(
            goal: .muscle, focus: [.chest, .sideDelts], weekdays: [.mon, .wed, .fri], sessionMinutes: 60, weeks: 8,
            exercises: .fresh)
        let prompt = AskTopic.newProgram.prompt(ProgramAsk(experience: .intermediate, block: block))
        #expect(prompt.contains("3 days a week on Monday, Wednesday and Friday, 60 minutes a workout at most"))
        #expect(prompt.contains("8 weeks, 7 that build and then a deload week."))
        #expect(prompt.contains("Bring up chest and side delts: put them first in their workouts"))
        #expect(prompt.contains("a fresh set of exercises"))
        #expect(prompt.count < 2_000)
    }

    @Test("a strength block keeps the main lifts heavy, and no days set says so")
    func newProgramStrength() {
        let prompt = ProgramAsk(goal: .strength, experience: .new, weekdays: []).prompt
        #expect(prompt.contains("to get stronger: on the days a week my Topset profile sets."))
        #expect(prompt.contains("Main barbell lifts 4–6 reps"))
        #expect(prompt.contains("Start each muscle near 8 (I'm new to lifting)"))
        #expect(!prompt.contains("minutes a workout"))
    }

    @Test("a day names the tool, the date, the day and the program, and ends where the lifter types")
    func day() {
        let topic = AskTopic.day(date: date, dayKey: "lower", programID: "prg_1", dayName: "Lower")
        let prompt = topic.prompt(ask)
        #expect(prompt.contains("propose_session_adjustment"))
        #expect(prompt.contains("day_key lower"))
        #expect(prompt.contains("program_id prg_1"))
        #expect(prompt.contains("skip_day"))
        #expect(prompt.hasSuffix("What's going on: "))
        #expect(prompt.count < 2_000)
    }

    @Test("an exercise names it by id and offers a program change only when asked")
    func exercise() {
        let topic = AskTopic.exercise(date: date, dayKey: "lower", programID: "prg_1", exerciseID: "back-squat")
        let prompt = topic.prompt(ask)
        #expect(prompt.contains("(back-squat)"))
        #expect(prompt.contains("swap_exercise"))
        #expect(prompt.contains("If I want it changed from now on, use propose_program_change"))
        #expect(prompt.count < 2_000)
    }

    @Test("the program uses propose_program_change, and the sheet says the change arrives here")
    func program() {
        let topic = AskTopic.program(programID: "prg_1")
        #expect(topic.prompt(ask).contains("propose_program_change against the version you read"))
        #expect(topic.title == "Change your program")
        #expect(topic.arrives.title == "The change shows up here")
        #expect(AskTopic.newProgram.arrives.title == "A draft shows up here")
    }

    @Test("a coach's program goes in as written, asks about gaps, and ends where the lifter pastes it")
    func coachProgram() {
        let prompt = AskTopic.coachProgram.prompt(ask)
        #expect(prompt.contains("attach a photo"))
        #expect(prompt.contains("Don't guess a number"))
        #expect(prompt.contains("both with as_written true"))
        #expect(prompt.contains("search_exercises call with names"))
        #expect(prompt.hasSuffix("The program: "))
        #expect(prompt.count < 2_000)
        #expect(AskTopic.coachProgram.arrives.title == "The program shows up here")
    }

    @Test("a session without a program asks for lifts to log, proposes nothing, and ends where the lifter types")
    func session() {
        let topic = AskTopic.session(date: date)
        let prompt = topic.prompt(ask)
        #expect(prompt.contains("get_training_summary"))
        #expect(prompt.contains("sets × rep range @ RPE"))
        #expect(prompt.contains("don't propose anything"))
        #expect(!prompt.contains("propose_session_adjustment"))
        #expect(prompt.hasSuffix("Time I have, and how I feel: "))
        #expect(topic.title == "Plan today's workout")
        #expect(topic.arrives.title == "Add the lifts it suggests")
    }
}
