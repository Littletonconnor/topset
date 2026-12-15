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

    @ViewBuilder
    var grid: some View {
        if items.isEmpty, !upcoming.isEmpty {
            Text("Home fills in as you train").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                .padding(.horizontal, Space.s1)
                .padding(.bottom, -Space.s2)
        }
        HomeGrid(
            items: items, upcoming: upcoming, data: data,
            content: HomeGridContent(
                stacked: stacked, pinned: pinned,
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

    func edit(_ next: [HomeItemRecord]) {
        board.save(items: next, byLifter: true)
        items = next
    }

    /// Works out the widgets' data off the main actor, then lets an untouched Home grow.
    func rebuild() async {
        data = await HomeData.load(from: context.container, now: now)
        let week = WeekDays(containing: now).interval
        let changes = activeProgram.map { program in
            let nextWeek = Calendar.current.date(byAdding: .day, value: 7, to: now) ?? now
            return ProgramBook(context: context).datedChanges(in: program, from: now, to: nextWeek)
        }
        let snapshot = HomeSnapshot(
            program: activeProgram, thisWeek: recent.filter { week.contains($0.startedAt) }, recent: recent,
            now: now, changes: changes ?? [])
        today = snapshot.today
        todayNote = snapshot.todayNote
        deload = WorkoutLog(context: context).earlyDeload(at: now)
        built = true
        grow()
    }

    /// Makes next week lighter, or puts the offer away; the card leaves either way.
    func answer(_ offer: EarlyDeload, take: Bool) {
        if take {
            ProgramBook(context: context).takeDeload(offer)
        } else {
            WorkoutLog(context: context).answer(offer)
        }
        Motion.animate(.layout) { deload = nil }
    }

    /// The AI stack's three newest findings, and the ones the lifter pinned,
    /// leaving out one just cleared while its Undo shows.
    func sortInsights() {
        let shown = insights.filter { $0.id != clearing.id }
        stacked = Array(shown.filter { $0.isStacked(at: now) }.prefix(3))
        pinned = Dictionary(shown.filter(\.pinned).map { ($0.id, $0) }) { first, _ in first }
    }

    /// Until the lifter edits Home: the stage's starting widgets at once, then
    /// every eligible widget while Home is still sparse, then one a day.
    /// Outlines of what is still to come fill an early Home's empty places.
    func grow() {
        guard layouts.first?.editedAt == nil else {
            upcoming = []
            return
        }
        let experience = athletes.first?.experience ?? .intermediate
        let stage = HomeStarter.stage(experience: experience, workouts: data.workouts)
        var facts = data.facts
        facts.hasInsights = !insights.isEmpty
        let today = LocalDate.string(for: now)
        var next = HomeStarter.tidy(items)
        if next.isEmpty {
            next = HomeStarter.firstItems(stage: stage, facts: facts)
            if next.contains(where: { !Self.isAIStack($0) }) { autoAddedOn = today }
        }
        while let item = HomeStarter.next(after: next, stage: stage, facts: facts) {
            let sparse = Self.units(next) < Self.fullUnits
            guard Self.isAIStack(item) || sparse || autoAddedOn != today else { break }
            if Self.isAIStack(item) { next.insert(item, at: 0) } else { next.append(item) }
            if !Self.isAIStack(item) { autoAddedOn = today }
            if !sparse, !Self.isAIStack(item) { break }
        }
        let room = min(2, max(0, Self.fullUnits - Self.units(next)))
        upcoming = HomeStarter.upcoming(after: next, facts: facts, limit: room)
        guard next != items else { return }
        board.save(items: next, byLifter: false)
        items = next
    }

    /// Two rows of the grid: four small widgets, or two medium ones.
    static let fullUnits = 4

    /// How much of the grid items fill: a small widget is one, medium two, large four.
    static func units(_ items: [HomeItemRecord]) -> Int {
        items.reduce(0) { total, item in
            switch item.size {
            case .small: total + 1
            case .medium: total + 2
            case .large: total + 4
            }
        }
    }

    static func isAIStack(_ item: HomeItemRecord) -> Bool {
        if case .aiStack = item { return true }
        return false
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
