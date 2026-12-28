import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Changes one goal: Easy, Challenging or Stretch, each with what it adds a
/// week, or any weight and reps. A lift with no sets yet has only the last.
struct GoalSheet: View {
    let goal: ProgramGoal
    /// The day the goals are due.
    let by: Date?
    let onSave: (GoalSet) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var picked: GoalSet
    @State private var pickingOwn = false

    /// - Parameter suggested: the goal to open on instead of the one set, from a week's suggestion.
    init(goal: ProgramGoal, by: Date?, suggested: GoalSet? = nil, onSave: @escaping (GoalSet) -> Void) {
        self.goal = goal
        self.by = by
        self.onSave = onSave
        let opened =
            suggested ?? goal.current ?? goal.offer?.choices.challenging ?? GoalSet(loadLb: 0, reps: goal.reps)
        _picked = State(initialValue: opened)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let offer = goal.offer { choices(offer) } else { OwnGoalFields(goal: $picked) }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: Self.title(goal.name)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                save
            }
            .navigationDestination(isPresented: $pickingOwn) {
                Form { OwnGoalFields(goal: $picked) }
                    .scrollContentBackground(.hidden)
                    .background(Palette.bg)
                    .navigationTitle("Pick your own")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { save }
            }
        }
        .cue(.selection, trigger: pickedChoice)
        .presentationDetents([.medium, .large])
    }

    /// The one of Topset's three picked; nil for a goal of the lifter's own.
    private var pickedChoice: Choice? {
        goal.offer.flatMap { offer in Self.choices(offer).first { $0.goal == picked } }
    }

    private var save: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button(role: .confirm) { onSave(picked) }.disabled(picked.loadLb <= 0)
        }
    }

    private func choices(_ offer: ProgramGoal.Offer) -> some View {
        let isOwn = pickedChoice == nil
        return Section {
            ForEach(Self.choices(offer)) { choice in
                GoalChoiceRow(
                    title: choice.title, detail: choice.detail, goal: choice.goal, isSelected: choice.goal == picked
                ) { picked = choice.goal }
            }
            GoalChoiceRow(
                title: String(localized: "Pick your own"), detail: String(localized: "Any weight and reps"),
                goal: isOwn ? picked : nil, isSelected: isOwn, opens: true
            ) { pickingOwn = true }
        } footer: {
            Text(verbatim: Self.footer(offer, by: by))
        }
    }

    /// One of Topset's three.
    struct Choice: Identifiable, Hashable {
        var title: String
        var detail: String
        var goal: GoalSet
        var id: String { title }
    }

    static func choices(_ offer: ProgramGoal.Offer) -> [Choice] {
        let climb = { (goal: GoalSet) in GoalText.climb(to: goal, from: offer) }
        let usual = climb(offer.choices.challenging)
        return [
            offer.choices.easy.map { Choice(title: String(localized: "Easy"), detail: climb($0), goal: $0) },
            Choice(
                title: String(localized: "Challenging"),
                detail: offer.isOwnPace ? String(localized: "\(usual), your usual") : usual,
                goal: offer.choices.challenging),
            Choice(
                title: String(localized: "Stretch"), detail: climb(offer.choices.stretch), goal: offer.choices.stretch),
        ].compactMap(\.self)
    }

    /// "Back Squat goal".
    static func title(_ lift: String) -> String { String(localized: "\(lift) goal") }

    /// "By January 3, starting from 240 × 5."
    static func footer(_ offer: ProgramGoal.Offer, by: Date?) -> String {
        let start = CheckInText.set(offer.start)
        guard let by else { return String(localized: "Starting from \(start).") }
        return String(localized: "By \(GoalText.day(by)), starting from \(start).")
    }
}

/// One goal to pick: a radio mark, what it asks a week and the set to hit.
private struct GoalChoiceRow: View {
    let title: String
    let detail: String
    let goal: GoalSet?
    let isSelected: Bool
    /// Tapping it opens a page of its own.
    var opens = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s3) {
                RadioMark(isSelected: isSelected)
                SideBySide {
                    AnswerText(title: title, detail: detail)
                } trailing: {
                    if let goal {
                        Text(verbatim: CheckInText.set(goal)).font(.topsetHeadline).monospacedDigit()
                            .foregroundStyle(Palette.ink)
                    }
                }
                if opens { Chevron() }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A weight and reps typed straight in.
private struct OwnGoalFields: View {
    @Binding var goal: GoalSet

    var body: some View {
        Section {
            NumberField(
                "Weight", value: $goal.loadLb, unit: WeightUnit.current.symbol, scale: WeightUnit.current.fromPounds(1),
                in: 0...1500)
            NumberField("Reps", count: $goal.reps, in: 1...BlockGoals.maxGoalReps)
        } footer: {
            Text("Your best set, with no reps left.")
        }
    }
}
