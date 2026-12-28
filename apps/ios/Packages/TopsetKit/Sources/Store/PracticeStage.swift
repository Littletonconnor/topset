import Foundation
import SwiftData
import Training

/// What one page of the guide runs on: a database in memory with a practice
/// lifter in it, so the app's own screens work in full and nothing done there
/// reaches History, records, friends, the server or an AI.
@MainActor
public struct PracticeStage {
    /// The moment in training a page needs.
    public enum Scene: Hashable, Sendable {
        /// Today's workout just opened, on a bench weight Topset is still finding.
        case workout
        /// Today's workout finished, every bench set at the top of its range.
        case finished
        /// Today's workout open again, with weeks of bench behind it.
        case swap
        /// Friends and a challenge of each kind running.
        case friends
        /// A program from this AI waiting for a review.
        case draft(author: String)
    }

    public let container: ModelContainer
    public let athlete: Athlete
    /// Today's workout, in the scenes that have one.
    public internal(set) var workout: Workout?
    /// What finishing it showed.
    public internal(set) var result: WorkoutResult?
    /// The AI's draft, in the scene that has one.
    public internal(set) var draftID: String?
    /// The main lift's place in the program, which a swap keeps.
    private let mainSlot = PracticeSeed.mainSlot
    /// Reads and sends nothing: it has no server to talk to.
    public let sync: SyncService

    /// Builds the scene for a lifter like `lifter`: the same name, experience,
    /// unit and way of rating sets. The database is made off the main actor and filled in short
    /// steps, so the page on screen never waits for the next one. Nil when it
    /// can't be made, and then the guide steps aside.
    public static func make(_ scene: Scene, like lifter: Athlete, at now: Date = .now) async -> PracticeStage? {
        do {
            return await PracticeStage(scene, like: lifter, in: try await makeContainer(), at: now)
        } catch {
            Diagnostics.report(error, area: "guide.practice")
            return nil
        }
    }

    @concurrent
    private nonisolated static func makeContainer() async throws -> ModelContainer {
        try TopsetStore.makeContainer(inMemory: true)
    }

    private init(_ scene: Scene, like lifter: Athlete, in container: ModelContainer, at now: Date) async {
        self.container = container
        athlete = PracticeSeed.lifter(like: lifter, in: container.mainContext)
        sync = SyncService(container: container)
        let seed = PracticeSeed(context: container.mainContext, athlete: athlete, now: now)
        switch scene {
        case .workout:
            await seed.startProgram(weeksAgo: 0)
            workout = seed.startToday()
        case .finished:
            await seed.startProgram(weeksAgo: 2)
            (workout, result) = seed.finishToday()
        case .swap:
            await seed.startProgram(weeksAgo: 2)
            workout = seed.startToday()
        case .friends:
            await seed.startProgram(weeksAgo: 2)
            seed.addFriends()
        case .draft(let author):
            await seed.startProgram(weeksAgo: 2)
            draftID = seed.addDraft(from: author)
        }
    }

    /// The AI's draft still waits for an answer.
    public var isDraftOpen: Bool {
        (Diagnostics.attempt { try container.mainContext.fetchCount(ProgramQuery.pendingProposals()) } ?? 0) > 0
    }

    /// The lift the pages are about, in today's workout; nil once it was swapped away.
    public var mainLift: WorkoutExercise? {
        workout?.orderedExercises.first { $0.exerciseID == PracticeSeed.mainLift }
    }

    /// The lift now in the main lift's place; nil until it was swapped.
    public var swappedLift: WorkoutExercise? {
        workout?.orderedExercises.first { $0.slotKey == mainSlot && $0.exerciseID != PracticeSeed.mainLift }
    }

    /// Next time's weight for the main lift, and how much it moved.
    public var nextTime: (loadLb: Double, change: Double)? {
        guard let next = result?.nextTimes.first(where: { $0.exerciseID == PracticeSeed.mainLift }),
            let load = next.loadLb, let lifted = next.sets.first?.loadLb
        else { return nil }
        return (load, load - lifted)
    }

    /// The practice program was edited, as Swap from now on does.
    public var programChanged: Bool {
        (ProgramBook(context: container.mainContext).activeProgram()?.current?.number ?? 1) > 1
    }
}
