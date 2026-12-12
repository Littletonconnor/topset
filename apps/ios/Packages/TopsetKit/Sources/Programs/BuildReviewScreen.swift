import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Step 3 of building: the whole block at a glance, when it starts, and Save.
struct BuildReviewScreen: View {
    let draft: PlanDraft
    let onSave: (Date) -> Void

    @Query(ProgramQuery.all()) private var programs: [Program]
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    @State private var startOn = ProgramCalendar.nextMonday()
    @State private var week = 1
    /// The connected AIs the footer names, worked out when they change.
    @State private var askChoice = AskAIChoice(connections: [], remembered: nil)

    var body: some View {
        let plan = draft.plan
        List {
            overviewSection
            Section(label: "Days") {
                ForEach(plan.days) { day in
                    DayRow(day: day).listRowBackground(Palette.surface1)
                }
            }
            Section {
                Picker("Start on", selection: $startOn) {
                    ForEach(mondays, id: \.self) { monday in
                        Text(verbatim: monday.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                            .tag(monday)
                    }
                }
                .listRowBackground(Palette.surface1)
                if let current {
                    LabeledContent("Replaces current program") {
                        Text(verbatim: current.name)
                    }
                    .listRowBackground(Palette.surface1)
                }
            } header: {
                SectionLabel("When")
            } footer: {
                Text(footer)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Review")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: connections, initial: true) {
            askChoice = AskAIChoice(connections: connections, remembered: nil)
        }
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(saveTitle, detail: nil) { onSave(startOn) }
                .disabled(!draft.isComplete)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private var overviewSection: some View {
        let plan = draft.plan
        return Section {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: plan.name).font(.topsetTitle1).foregroundStyle(Palette.ink)
                Text(verbatim: subtitle).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .listRowBackground(Color.clear)
            WeekChips(weeks: plan.weeks, current: nil, deload: plan.deload, selected: $week)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            HStack(spacing: Space.s2) {
                StatTile("Sessions", value: "\(plan.days.count * plan.weeks)")
                StatTile("Sets a week", value: "\(plan.days.reduce(0) { $0 + PlanText.sets(in: $1) })")
                StatTile("Per session", value: "~\(averageMinutes)", unit: "min")
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        } header: {
            StepHeader(step: 3, title: "Review")
        }
    }

    private var current: Program? {
        programs.first { $0.status == .active }
    }

    /// "Muscle · 8 weeks · double progression".
    private var subtitle: String {
        let goal = draft.goal.rawValue.prefix(1).uppercased() + draft.goal.rawValue.dropFirst()
        return "\(goal) · \(draft.plan.weeks) weeks · \(PlanText.progression(draft.plan.progression).lowercased())"
    }

    private var averageMinutes: Int {
        let days = draft.plan.days
        guard !days.isEmpty else { return 0 }
        let total = days.reduce(0) { $0 + PlanText.minutes($1, defaultRest: { Catalog.defaultRest($0) }) }
        return total / days.count
    }

    /// This week's Monday and the five after it.
    private var mondays: [Date] {
        let calendar = Calendar.current
        let next = ProgramCalendar.nextMonday()
        let thisWeek = calendar.date(byAdding: .day, value: -7, to: next) ?? next
        let first = calendar.isDateInToday(next) ? next : thisWeek
        return (0..<6).compactMap { calendar.date(byAdding: .day, value: 7 * $0, to: first) }
    }

    private var saveTitle: String {
        if Calendar.current.isDateInToday(startOn) { return "Save and start today" }
        if startOn < .now { return "Save and start this week" }
        return "Save and start \(startOn.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))"
    }

    private var footer: String {
        let replaced = current.map { "\($0.name) moves to Your programs. " } ?? ""
        return replaced + Self.aiFooter(askChoice)
    }

    /// Who can read the program once saved: the connected AIs by name.
    static func aiFooter(_ choice: AskAIChoice) -> String {
        let after = String(localized: "Nothing changes without your OK.")
        guard !choice.entries.isEmpty else {
            return String(localized: "Once you connect an AI, it can read this program and propose changes as drafts.")
                + " " + after
        }
        let names = choice.entries.map(\.client.name).formatted(.list(type: .and))
        return String(localized: "\(names) can read this program once it's saved, and propose changes as drafts.")
            + " " + after
    }
}
