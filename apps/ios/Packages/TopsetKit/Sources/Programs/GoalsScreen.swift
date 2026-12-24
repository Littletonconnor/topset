import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The program's goals: a set to hit on each main lift by its last full week.
/// Topset suggests each from the lift's pace; tap one to change it. Until
/// goals are set, one button takes every suggestion.
struct GoalsScreen: View {
    let program: Program

    @Environment(\.modelContext) private var context
    @State private var suggestions: [GoalSuggestion] = []
    @State private var loaded = false
    @State private var editing: GoalSuggestion?

    /// When the goals are due: the last full week, never a deload.
    private var due: String {
        let same = String(localized: "Sets at other reps count when they're as strong.")
        guard let plan = program.current?.plan, plan.lastFullWeek < plan.weeks else {
            return String(localized: "Hit each goal by the program's last day. \(same)")
        }
        return String(localized: "Hit each goal by the end of week \(plan.lastFullWeek), your last full week. \(same)")
    }

    var body: some View {
        List {
            SceneSection(
                SceneCard(
                    suggestions.first?.exerciseID ?? "deadlift", title: Text("What this program is for"),
                    detail: loaded && suggestions.isEmpty
                        ? Text("Goals come from your main lifts. Add a squat, press, deadlift or row to set one.")
                        : Text(verbatim: program.name)))
            if !suggestions.isEmpty {
                Section {
                    ForEach(suggestions) { suggestion in
                        Button {
                            editing = suggestion
                        } label: {
                            row(suggestion).contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint(Text("Changes the goal"))
                    }
                } footer: {
                    Text(verbatim: due)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Goals")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            if suggestions.contains(where: { $0.current == nil && $0.start != nil }) {
                PrimaryButton("Use these goals") {
                    ProgramBook(context: context).useGoals(suggestions, for: program)
                    Task { await load() }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
        .sheet(item: $editing) { suggestion in
            GoalSheet(suggestion: suggestion) { set in
                ProgramBook(context: context).setGoal(set, exerciseID: suggestion.exerciseID, for: program)
                editing = nil
                Task { await load() }
            }
        }
        .task { await load() }
    }

    /// The lift, its goal or Topset's suggestion (blue, still to be picked), and where it starts.
    private func row(_ suggestion: GoalSuggestion) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(suggestion.exerciseID, size: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: suggestion.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: detail(suggestion)).font(.topsetFootnote).monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s3)
            VStack(alignment: .trailing, spacing: 2) {
                Text(verbatim: Self.value(suggestion))
                    .font(.topsetBody).monospacedDigit()
                    .foregroundStyle(suggestion.current == nil ? Palette.accentText : Palette.ink)
                if suggestion.current == nil, suggestion.start != nil {
                    Text("Suggested").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    /// The goal, else Topset's suggestion; "Set" for a lift with no sets to suggest from.
    static func value(_ suggestion: GoalSuggestion) -> String {
        guard suggestion.current != nil || suggestion.start != nil else { return String(localized: "Set") }
        return CheckInText.set(suggestion.current ?? suggestion.suggested)
    }

    /// "You could do about 280 lb × 4 when this started".
    static func atStart(_ start: GoalSet) -> String {
        String(localized: "You could do about \(CheckInText.set(start)) when this started")
    }

    private func detail(_ suggestion: GoalSuggestion) -> String {
        guard let start = suggestion.start else { return String(localized: "Log a set to get a suggestion") }
        return Self.atStart(start)
    }

    private func load() async {
        suggestions = await CheckInBuilder.suggestions(in: context.container, programID: program.id, at: .now)
        loaded = true
    }
}
