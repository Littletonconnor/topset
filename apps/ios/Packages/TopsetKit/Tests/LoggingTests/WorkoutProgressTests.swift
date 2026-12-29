import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Logging

@MainActor
@Suite("Workout progress")
struct WorkoutProgressTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("the current set is the first not yet logged")
    func current() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let entry = log.add(bench, to: workout, for: nil)
        let first = try #require(entry.orderedSets.first)
        log.log(first, via: .row, restSeconds: 90)

        let progress = WorkoutProgress(workout)
        #expect(progress.loggedCount == 1)
        #expect(progress.totalCount == 3)
        #expect(progress.current?.id == entry.orderedSets[1].id)
    }

    @Test("going out of order, the next set follows the lift being worked on")
    func outOfOrder() throws {
        let workout = log.start()
        let row = log.add(try #require(Catalog.exercise("barbell-row")), to: workout, for: nil)
        log.addSet(to: row, warmup: true)
        let press = log.add(try #require(Catalog.exercise("overhead-press")), to: workout, for: nil)
        let start = Date(timeIntervalSince1970: 1_000_000)
        log.log(press.orderedSets[0], via: .row, restSeconds: 150, at: start)
        log.log(press.orderedSets[1], via: .row, restSeconds: 150, at: start.addingTimeInterval(200))

        let progress = WorkoutProgress(workout)
        #expect(progress.lastLogged?.id == press.orderedSets[1].id)
        #expect(progress.current?.id == press.orderedSets[2].id)
        #expect(progress.opening == press.id)

        for (index, set) in press.orderedSets.enumerated().dropFirst(2) {
            log.log(set, via: .row, restSeconds: 0, at: start.addingTimeInterval(400 + Double(index)))
        }
        let done = WorkoutProgress(workout)
        #expect(done.current?.id == row.orderedSets.first?.id)
        #expect(done.current?.type == .warmup)
    }

    @Test("the open card says where its set sits: Set 2 of 3, Warm-up 1 of 2, and no count for a lone warm-up")
    func titles() throws {
        let workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        log.addSet(to: bench, warmup: true)
        let one = bench.orderedSets
        #expect(WorkoutProgress.title(of: one[0], label: "W", in: one) == "Warm-up")
        #expect(WorkoutProgress.title(of: one[2], label: "2", in: one) == "Set 2 of 3")
        log.addSet(to: bench, warmup: true)
        let two = bench.orderedSets
        #expect(WorkoutProgress.title(of: two[0], label: "W", in: two) == "Warm-up 1 of 2")
    }

    @Test("warm-ups are labelled W and working sets count from 1")
    func labels() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let entry = log.add(bench, to: workout, for: nil)
        log.addSet(to: entry, warmup: true)
        let sets = entry.orderedSets
        #expect(sets.map { WorkoutProgress.label(of: $0, in: sets) } == ["W", "1", "2", "3"])
    }

    @Test("a superset goes in rounds, labels its sets 1A and 1B, and opens as one")
    func superset() throws {
        let workout = log.start()
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        let curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: workout, for: nil)
        let plank = log.add(try #require(Catalog.exercise("plank")), to: workout, for: nil)
        log.arrangeSuperset([press, curl], restSeconds: 90)
        let first = try #require(press.orderedSets.first)
        log.log(first, via: .row, restSeconds: 0)

        let progress = WorkoutProgress(workout)
        #expect(progress.current?.id == curl.orderedSets.first?.id)
        #expect(progress.blocks.map(\.count) == [2, 1])
        #expect(WorkoutProgress.label(of: first, in: press.orderedSets) == "1A")
        // The tiles say which lift, so the card counts its sets as any other lift's.
        #expect(WorkoutProgress.title(of: first, label: "1A", in: press.orderedSets) == "Set 1 of 3")
        #expect(progress.block(of: curl.id)?.map(\.exercise.id) == [press.id, curl.id])
        #expect(progress.nextOpen(after: press.id)?.exercise.id == plank.id)
        #expect(!progress.isBlockDone(curl.id))
    }

    @Test("VoiceOver's double tap logs the set on screen: the lift swiped to, or the superset's lift tapped")
    func setOnScreen() throws {
        let workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        let curl = log.add(try #require(Catalog.exercise("lying-leg-curl")), to: workout, for: nil)
        log.arrangeSuperset([press, curl], restSeconds: 90)
        log.log(bench.orderedSets[0], via: .row, restSeconds: 0)

        let progress = WorkoutProgress(workout)
        let rows = ExerciseRow.rows(progress.blocks)
        #expect(progress.toCheck(on: rows[0], chosen: nil)?.id == bench.orderedSets[1].id)
        #expect(progress.toCheck(on: rows[1], chosen: nil)?.id == press.orderedSets[0].id)
        #expect(progress.toCheck(on: rows[1], chosen: curl.id)?.id == curl.orderedSets[0].id)

        // Nothing left on the page: the next set anywhere.
        for set in press.orderedSets + curl.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        let done = WorkoutProgress(workout)
        #expect(done.toCheck(on: ExerciseRow.rows(done.blocks)[1], chosen: nil)?.id == bench.orderedSets[1].id)
    }

    @Test("a set's figure reads load × reps, or just reps before it has a weight")
    func figure() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let set = try #require(log.add(bench, to: workout, for: nil).orderedSets.first)
        log.update(set, loadLb: 185, reps: 8)
        #expect(WorkoutProgress.figure(of: set) == "185 × 8")
        log.update(set, loadLb: nil, reps: 8)
        #expect(WorkoutProgress.figure(of: set) == "8 reps")
    }

    @Test("the next set's exercise opens, and the next open lift skips finished ones")
    func pages() throws {
        let workout = log.start()
        let squat = log.add(try #require(Catalog.exercise("back-squat")), to: workout, for: nil)
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let row = log.add(try #require(Catalog.exercise("barbell-row")), to: workout, for: nil)
        for set in bench.orderedSets { log.log(set, via: .row, restSeconds: 0) }

        let progress = WorkoutProgress(workout)
        #expect(progress.opening == squat.id)
        #expect(progress.entry(bench.id)?.isDone == true)
        #expect(progress.nextOpen(after: squat.id)?.exercise.id == row.id)
        #expect(progress.nextOpen(after: row.id)?.exercise.id == squat.id)
        #expect(progress.nextOpen(after: nil)?.exercise.id == squat.id)
    }

    @Test("with every set logged nothing opens")
    func allDone() throws {
        let workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in bench.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        let progress = WorkoutProgress(workout)
        #expect(progress.opening == nil)
        #expect(progress.nextOpen(after: bench.id) == nil)
    }
}

extension WorkoutProgressTests {
    @Test("a warm-up skipped past never comes back as the next set, or counts as one to do")
    func skippedWarmUp() throws {
        let workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        log.addSet(to: bench, warmup: true)
        let row = log.add(try #require(Catalog.exercise("barbell-row")), to: workout, for: nil)
        let warmUp = try #require(bench.orderedSets.first)
        #expect(warmUp.isToDo)
        let working = bench.orderedSets.filter { $0.type != .warmup }
        log.log(working[0], via: .row, restSeconds: 0)
        #expect(warmUp.isPassed)
        #expect(!warmUp.isToDo)
        #expect(WorkoutProgress(workout).current?.id == working[1].id)
        for set in working.dropFirst() { log.log(set, via: .row, restSeconds: 0) }
        let progress = WorkoutProgress(workout)
        #expect(progress.isBlockDone(bench.id))
        #expect(progress.current?.id == row.orderedSets.first?.id)
        #expect(progress.totalCount == working.count + row.orderedSets.count)
    }
}
