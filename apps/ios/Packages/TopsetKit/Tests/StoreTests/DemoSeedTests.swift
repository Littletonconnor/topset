import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Demo seed")
struct DemoSeedTests {
    let container: ModelContainer
    /// What a seed keeps on the phone goes here, away from the other tests.
    private let defaults: UserDefaults

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "demo-seed-\(UUID().uuidString)"))
    }

    private var context: ModelContext { container.mainContext }

    private func seed(_ scenario: DemoSeed.Scenario) {
        DemoSeed.apply(scenario.rawValue, to: context, defaults: defaults)
    }

    private func workouts() throws -> [Workout] {
        try context.fetch(FetchDescriptor<Workout>())
    }

    @Test("every scenario leaves a lifter on the phone", arguments: DemoSeed.Scenario.allCases)
    func everyScenarioSetsUpALifter(_ scenario: DemoSeed.Scenario) throws {
        seed(scenario)
        let athlete = try #require(Profile(context: context).current())
        #expect(athlete.basicsAnswered == (scenario != .justSignedUp))
    }

    @Test("a name that isn't a scenario leaves the phone empty")
    func unknownNameDoesNothing() {
        DemoSeed.apply("nobody", to: context)
        #expect(Profile(context: context).current() == nil)
    }

    @Test("a phone with a lifter on it is left alone")
    func seededPhoneIsLeftAlone() throws {
        seed(.noProgram)
        let before = try workouts().count
        seed(.year)
        #expect(try workouts().count == before)
    }

    @Test("week3 runs Claude's program with a draft waiting")
    func week3RunsAProgram() throws {
        seed(.week3)
        #expect(ProgramBook(context: context).activeProgram() != nil)
        #expect(try context.fetch(ProgramQuery.pendingProposals()).count == 1)
        #expect(try workouts().count == 6)
    }

    @Test("last-week is in its program's last week with goals set, so Today asks what's next")
    func lastWeekAsksWhatsNext() throws {
        seed(.lastWeek)
        let defaults = try #require(UserDefaults(suiteName: "last-week-\(UUID().uuidString)"))
        let due = try #require(CheckInBuilder(context: context, defaults: defaults).due())
        #expect(due.asksWhatsNext)
        #expect(!due.goals.isEmpty)
        #expect(!due.results.isEmpty)
    }

    @Test("first-day has a program and nothing logged")
    func firstDayHasNothingLogged() throws {
        seed(.firstDay)
        #expect(ProgramBook(context: context).activeProgram() != nil)
        #expect(try workouts().isEmpty)
    }

    @Test("kilograms reads loads in kilograms")
    func kilogramsSwitchesUnits() throws {
        seed(.kilograms)
        let profile = Profile(context: context)
        let athlete = try #require(profile.current())
        #expect(profile.preferences(of: athlete).units == .kilograms)
    }

    @Test("mid-workout has a workout running with two sets logged")
    func midWorkoutIsRunning() throws {
        seed(.midWorkout)
        let workout = try #require(WorkoutLog(context: context).activeWorkout())
        let logged = workout.exercises.flatMap(\.sets).filter(\.isLogged)
        #expect(workout.exercises.count == 2)
        #expect(logged.count == 2)
    }

    @Test("layoff's last workout is five weeks back")
    func layoffIsFiveWeeksBack() throws {
        seed(.layoff)
        let last = try #require(try workouts().map(\.startedAt).max())
        let days = try #require(Calendar.iso.dateComponents([.day], from: last, to: .now).day)
        #expect(days >= 5 * 7)
        #expect(ProgramBook(context: context).activeProgram() != nil)
    }

    @Test("no-program logs history with no program or draft")
    func noProgramHasHistoryOnly() throws {
        seed(.noProgram)
        #expect(ProgramBook(context: context).activeProgram() == nil)
        #expect(try context.fetch(ProgramQuery.pendingProposals()).isEmpty)
        #expect(try workouts().count == 6)
    }

    @Test("runner has weeks of runs, walks and spin classes beside the lifts")
    func runnerRunsAndWalks() {
        seed(.runner)
        #expect(RunQuery.runs(in: context).count >= 20)
        #expect(RunQuery.runs(in: context, walks: true).count >= 6)
        #expect(RunQuery.cardio(in: context).count { $0.family == .ride } >= 9)
        #expect(RunQuery.cardio(in: context).count { $0.exerciseID == "stationary-bike" } >= 9)
        #expect(ProgramBook(context: context).activeProgram() == nil)
    }

    @Test("friends reads every record the friends screens show")
    func friendsHaveRaces() throws {
        seed(.friends)
        let state = try #require(try context.fetch(FetchDescriptor<FriendsState>()).first)
        #expect(state.hasFriends)
        #expect(state.tab.people.count == 8)
        #expect(state.challenges.running.count == 5)
        #expect(state.challenges.invites.count == 3)
        #expect(state.challenges.past.count == 3)
        #expect(state.clubs.clubs.isEmpty)
        #expect(state.runsTogether.asks.count == 1)
        #expect(state.month?.people.count == 4)
        #expect(try context.fetch(FetchDescriptor<FriendPageState>()).first?.page != nil)
        #expect(try context.fetch(FetchDescriptor<FriendLiftsState>()).first?.lifts?.friends.count == 3)
    }

    @Test("full-bar has every planned workout done")
    func fullBarIsFull() throws {
        seed(.fullBar)
        let state = try #require(try context.fetch(FetchDescriptor<FriendsState>()).first)
        let week = try #require(state.tab.week)
        #expect(week.plates.count == week.planned)
    }

    @Test("first-friend has one friend and nothing running")
    func firstFriendHasNothingRunning() throws {
        seed(.firstFriend)
        let state = try #require(try context.fetch(FetchDescriptor<FriendsState>()).first)
        #expect(state.tab.people.filter { !$0.me }.count == 1)
        #expect(state.challenges.running.isEmpty)
    }

    @Test("year logs two workouts a week for 52 weeks")
    func yearIsAYear() throws {
        seed(.year)
        #expect(try workouts().count == 104)
    }

    @Test("a year's lighter weeks sit under the week before and the next week climbs past it")
    func lighterWeeksDip() throws {
        let rows = DemoSeed.csv(now: .now, weeks: 5, lighterEvery: 4)
            .split(separator: "\n")
            .filter { $0.contains("Barbell Bench Press,working") }
            .compactMap { Double($0.split(separator: ",")[5]) }
        // Three working sets a week, one bench day a week.
        let weekly = stride(from: 0, to: rows.count, by: 3).map { rows[$0] }
        #expect(weekly == [185, 190, 195, 180, 200])
    }

    @Test("a year's progress slows after 12 weeks, ending at a load an intermediate reaches")
    func yearProgressSlows() {
        let bench = DemoSeed.csv(now: .now, weeks: 52, lighterEvery: 4)
            .split(separator: "\n")
            .filter { $0.contains("Barbell Bench Press,working") }
            .compactMap { Double($0.split(separator: ",")[5]) }
        #expect(bench.max() == 275)
    }
}
