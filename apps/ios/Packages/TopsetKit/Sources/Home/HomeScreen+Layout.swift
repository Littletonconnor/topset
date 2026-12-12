import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Home's grid: building the data, growing an untouched Home, and the
/// lifter's edits. Every edit writes to the phone at once through `HomeBoard`.
extension HomeScreen {
    var board: HomeBoard { HomeBoard(context: context) }
    var items: [HomeItemRecord] { layouts.first?.items ?? [] }

    @ViewBuilder
    var grid: some View {
        if items.isEmpty {
            Text("Home fills in as you train").font(.topsetHeadline).foregroundStyle(Palette.ink2)
        }
        HomeGrid(
            items: items, data: data,
            content: HomeGridContent(
                stacked: Array(insights.filter { $0.isStacked(at: now) }.prefix(3)),
                pinned: Dictionary(insights.filter(\.pinned).map { ($0.id, $0) }) { first, _ in first },
                hasAI: !connections.isEmpty, handlers: handlers),
            editing: editing, actions: actions)
    }

    var actions: HomeGridActions {
        HomeGridActions(
            route: onRoute,
            setGoal: { sheet = .goal },
            resize: { id, size in edit(items.map { $0.id == id ? $0.resized(to: size) : $0 }) },
            remove: { id in edit(items.filter { $0.id != id }) },
            shift: { id, step in edit(HomeGridRows.shift(id, by: step, in: items)) },
            edit: { editing = true })
    }

    func edit(_ items: [HomeItemRecord]) {
        board.save(items: items, byLifter: true)
    }

    /// Works out the widgets' data, then lets an untouched Home grow.
    func rebuild() {
        let oldest = (try? context.fetch(Self.oldestWorkout()))?.first
        let total = (try? context.fetchCount(WorkoutQuery.completed())) ?? recent.count
        let inputs = HomeData.Inputs(
            workouts: recent, totalWorkouts: total, firstWorkoutAt: oldest?.startedAt, stats: stats,
            program: activeProgram, health: health, goals: goals)
        data = HomeData(inputs, now: now)
        built = true
        grow()
    }

    /// Until the lifter edits Home: the stage's starting widgets at once, then
    /// one newly eligible widget a day.
    func grow() {
        guard layouts.first?.editedAt == nil else { return }
        let experience = athletes.first?.experience ?? .intermediate
        let stage = HomeStarter.stage(experience: experience, workouts: data.workouts)
        var facts = data.facts
        facts.hasInsights = !insights.isEmpty
        var next = items
        let today = LocalDate.string(for: now)
        if next.isEmpty {
            next = HomeStarter.firstItems(stage: stage, facts: facts)
            if next.contains(where: { !Self.isAIStack($0) }) { autoAddedOn = today }
        } else if let item = HomeStarter.next(after: next, stage: stage, facts: facts),
            Self.isAIStack(item) || autoAddedOn != today
        {
            if Self.isAIStack(item) { next.insert(item, at: 0) } else { next.append(item) }
            if !Self.isAIStack(item) { autoAddedOn = today }
        }
        if next != items { board.save(items: next, byLifter: false) }
    }

    static func isAIStack(_ item: HomeItemRecord) -> Bool {
        if case .aiStack = item { return true }
        return false
    }

    static func oldestWorkout() -> FetchDescriptor<Workout> {
        var descriptor = WorkoutQuery.completed()
        descriptor.sortBy = [SortDescriptor(\.startedAt)]
        descriptor.fetchLimit = 1
        return descriptor
    }
}

/// The sheets Home opens itself.
enum HomeSheet: Identifiable {
    case gallery
    case goal
    case aiSettings
    case insight(HomeInsight)

    var id: String {
        switch self {
        case .gallery: "gallery"
        case .goal: "goal"
        case .aiSettings: "ai"
        case .insight(let insight): insight.id
        }
    }
}

/// While a workout is open, Home shows its exercises first; the widgets wait below.
struct ThisWorkoutList: View {
    let workout: Workout

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("This workout").font(.topsetHeadline)
            VStack(spacing: 0) {
                ForEach(workout.orderedExercises) { exercise in
                    let done = exercise.sets.count(where: \.isLogged)
                    HStack {
                        Text(exercise.name).font(.topsetBody).lineLimit(1)
                        Spacer()
                        Text("\(done) of \(exercise.sets.count) sets").font(.topsetFootnote).foregroundStyle(
                            Palette.ink2)
                        if done == exercise.sets.count, done > 0 {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.statusUp)
                        }
                    }
                    .padding(.horizontal, Space.s4)
                    .frame(minHeight: HitTarget.min)
                }
            }
            .homeCard()
        }
    }
}
