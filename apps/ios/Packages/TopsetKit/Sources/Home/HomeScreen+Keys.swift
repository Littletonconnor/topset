import Contracts
import Foundation
import Store
import SwiftData
import Training

/// What each of Today's reads was last worked out from; nil until it has run.
struct HomeMarks {
    var rebuild: PhoneMark?
    var ownSets: PhoneMark?
    var maxSteps: PhoneMark?
}

/// What Home watches to know when to work its cards out again.
extension HomeScreen {
    var activeProgram: Store.Program? { programs.first { $0.status == .active } }

    /// Runs `work` unless nothing was saved since it last finished for the same
    /// `key`: coming back to Today with nothing changed reads nothing again.
    func once(
        _ mark: WritableKeyPath<HomeMarks, PhoneMark?>, for key: some Hashable, work: () async -> Void
    ) async {
        let next = PhoneMark([AnyHashable(key), AnyHashable(now), AnyHashable(restoredSoFar)])
        guard marks[keyPath: mark] != next else { return }
        await work()
        // Left for another tab halfway: the next visit does it again.
        guard !Task.isCancelled else { return }
        marks[keyPath: mark] = next
    }

    func readOwnSets() async { ownSets = await OwnSetsReader.due(in: context.container, at: now) }

    func readMaxSteps() async { maxSteps = await MaxSteps.due(in: context.container, at: now) }

    /// Changes whenever anything a widget draws does. A hash, because Home
    /// works this out every time it draws, over twelve weeks of workouts.
    var rebuildKey: Int {
        var key = Hasher()
        // A new day has its own plan, open since yesterday or not.
        key.combine(LocalDate.string(for: now))
        for workout in recent {
            key.combine(workout.id)
            key.combine(workout.rev)
        }
        for lift in stats { Self.add(lift, to: &key) }
        for program in programs {
            key.combine(program.id)
            key.combine(program.current?.number)
            key.combine(program.status)
            key.combine(program.startedOn)
            key.combine(program.resumes.count)
        }
        // A rest day, moved day or lighter day, made or undone, changes today's card.
        key.combine(activeProgram?.overrides.filter(\.isActive).map(\.id).sorted())
        for metric in latestHealth {
            key.combine(metric.externalID)
            key.combine(metric.updatedAt)
        }
        for goal in goals {
            key.combine(goal.id)
            key.combine(goal.status)
            key.combine(goal.loadLb)
            key.combine(goal.reps)
        }
        key.combine(insights.isEmpty)
        key.combine(checkInAnsweredAt)
        key.combine(checkInOpenedAt)
        key.combine(weightChangedAt)
        key.combine(soreChangedAt)
        key.combine(maxDayChangedAt)
        key.combine(timeOff.answers)
        return key.finalize()
    }

    /// A year of workouts is read once a day, and again when the program changes or the lifter answers.
    var ownSetsKey: [String] {
        [
            LocalDate.string(for: now), activeProgram?.id ?? "", "\(activeProgram?.current?.number ?? 0)",
            "\(ownSetsChangedAt)", "\(weightChangedAt)", "\(soreChangedAt)", "\(checkInAnsweredAt)",
        ]
    }

    /// Read again after each workout, when the program changes or the lifter answers.
    var maxStepsKey: [String] {
        [
            LocalDate.string(for: now), activeProgram?.id ?? "", "\(activeProgram?.current?.number ?? 0)",
            activeProgram?.startedOn ?? "", maxStepsAnswered,
        ] + recent.map { "\($0.id):\($0.rev)" }
    }

    /// A lift's best and its stall, so a new record or a stalled lift rebuilds Home.
    private static func add(_ stats: ExerciseStats, to key: inout Hasher) {
        key.combine(stats.exerciseID)
        key.combine(stats.bestAt)
        key.combine(stats.stalledAt)
        key.combine(stats.stallAnsweredAt)
        key.combine(stats.nextLoadLb)
        key.combine(stats.nextClimb)
    }

    /// Changes whenever the news, the pinned charts, or the AI connection does.
    var progressKey: ProgressKey {
        ProgressKey(
            news: highlights, items: items, hasAI: !connections.isEmpty)
    }

    struct ProgressKey: Equatable {
        let news: [HomeHighlight]
        let items: [HomeItemRecord]
        let hasAI: Bool
    }

    /// Changes whenever an insight's place on Home does.
    var insightKey: Int {
        var key = Hasher()
        key.combine(LocalDate.string(for: now))
        for insight in insights {
            key.combine(insight.id)
            key.combine(insight.status)
            key.combine(insight.updatedAt)
            key.combine(insight.pinned)
            key.combine(insight.hiddenUntil)
        }
        return key.finalize()
    }
}
