import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The program's goals: a set to hit on each big lift by its last full week,
/// what is left to add and how each is going, a pin for each. Topset sets them from each
/// lift's own pace; tap one to change it.
struct GoalsScreen: View {
    let program: Program

    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    @State private var goals: ProgramGoals?
    @State private var editing: ProgramGoal?

    private var light: TrailLight { TrailLight(at: skyTime ?? .now) }

    var body: some View {
        SkyPage(title: String(localized: "Your goals"), light: light) { place in
            header(place)
        } rest: {
            if let goals, !goals.goals.isEmpty { rows(goals) }
        }
        .sheet(item: $editing) { goal in
            GoalSheet(goal: goal, by: goals?.by) { set in
                ProgramBook(context: context).setGoal(set, exerciseID: goal.exerciseID, for: program)
                editing = nil
                Task { await load() }
            }
        }
        .task {
            await ProgramBook(context: context).setMissingGoals()
            await load()
        }
    }

    private func header(_ place: SkyPlace) -> some View {
        let pins = GoalPinWords.pins(goals?.goals ?? [])
        // The sky is there from the first frame, before the goals are read.
        return SkyHeader(
            pins.isEmpty ? .lifter(goals?.goals.first?.exerciseID ?? "deadlift") : .pins(pins), place: place,
            light: light
        ) {
            SkyWords(
                eyebrow: String(localized: "Your goals"), title: goals.map(Self.title) ?? "",
                detail: goals.map(Self.detail))
        } ground: {
            GoalPins.Names(pins, light: light, hasLifts: false)
        }
    }

    private func rows(_ goals: ProgramGoals) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            VStack(spacing: 0) {
                ForEach(goals.goals) { goal in
                    if goal.id != goals.goals.first?.id { Divider().padding(.leading, GoalRow.inset) }
                    Button {
                        editing = goal
                    } label: {
                        GoalRow(goal)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Changes the goal"))
                }
            }
            .cardSurface()
            if let footer = Self.footer(goals) {
                Text(verbatim: footer).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
        }
    }

    /// "Lift these by January 3", or that the first sets come first.
    static func title(_ goals: ProgramGoals) -> String {
        if goals.goals.isEmpty { return String(localized: "What this program is for") }
        guard goals.goals.contains(where: { $0.current != nil || $0.offer != nil }) else {
            return String(localized: "Your goals come from your first sets")
        }
        return goals.isPast
            ? String(localized: "Your goals ran to \(GoalText.day(goals.by))")
            : String(localized: "Lift these by \(GoalText.day(goals.by))")
    }

    static func detail(_ goals: ProgramGoals) -> String {
        if goals.goals.isEmpty {
            return String(localized: "Goals come from your main lifts. Add a squat, press, deadlift or row to set one.")
        }
        guard goals.goals.contains(where: { $0.current != nil || $0.offer != nil }) else {
            return String(localized: "Train each lift once")
        }
        return goals.goals.contains { $0.progress != nil }
            ? String(localized: "A full pin is your goal.") : String(localized: "They count from your first workout.")
    }

    /// Where the goals come from, then once a week is finished what On pace means. Nil once their day has passed.
    static func footer(_ goals: ProgramGoals) -> String? {
        if goals.isPast { return nil }
        guard goals.goals.contains(where: { $0.current != nil }) else {
            return String(localized: "Know what you want to lift? Tap one to set it now.")
        }
        return goals.weeksDone == 0
            ? String(localized: "Set from how fast each lift has been going up. Tap one to change it.")
            : String(
                localized:
                    "On pace means you’ll get there by \(GoalText.day(goals.by)) if the lift keeps going up like this.")
    }

    private func load() async {
        goals = await CheckInBuilder.goals(in: context.container, programID: program.id, at: .now)
    }
}
