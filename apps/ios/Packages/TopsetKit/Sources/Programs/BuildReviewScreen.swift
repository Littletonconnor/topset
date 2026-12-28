import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Step 3 of building: the block at a glance, its name, already filled in,
/// when it starts and its days, then Save. It starts today when today is one of its days.
struct BuildReviewScreen: View {
    @Bindable var draft: PlanDraft
    /// Above the name: the builder's last step, or a program Topset built.
    var label: String = String(localized: "Step 3 of 3 · Review")
    /// Find my program skips the basics, so its review offers set days or any days.
    var choosesSchedule = false
    let onSave: (Date) -> Void

    @Query(ProgramQuery.all()) private var programs: [Program]
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    @State private var startOn: Date
    /// The plan's fit check, worked out when the plan changes.
    @State private var fit: [ProgramFit.Finding] = []
    /// The connected AIs the footer names, worked out when they change.
    @State private var askChoice = AskAIChoice(connections: [], remembered: nil)

    init(
        draft: PlanDraft, label: String? = nil, choosesSchedule: Bool = false, startOn: Date? = nil,
        onSave: @escaping (Date) -> Void
    ) {
        self.draft = draft
        if let label { self.label = label }
        self.choosesSchedule = choosesSchedule
        self.onSave = onSave
        _startOn = State(initialValue: startOn ?? ProgramCalendar.defaultStart(for: draft.plan.days))
    }

    var body: some View {
        let plan = draft.plan
        List {
            overviewSection
            Section(label: "Name") {
                TextField("Name", text: $draft.plan.name, prompt: Text(verbatim: draft.suggestedName))
                    .textInputAutocapitalization(.words)
                    .listRowBackground(Palette.surface1)
            }
            if !fit.isEmpty { fitSection }
            if choosesSchedule {
                Section {
                    SchedulePicker(draft: draft).listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                } header: {
                    SectionLabel("When you train")
                } footer: {
                    if plan.schedule == .anyDays { Text(verbatim: SchedulePicker.footer(days: plan.days.count)) }
                }
            }
            Section {
                LabeledContent("Deload", value: PlanText.deload(plan.deload)).listRowBackground(Palette.surface1)
                LabeledContent("Each week", value: PlanText.eachWeek(plan)).listRowBackground(Palette.surface1)
                if !choosesSchedule {
                    LabeledContent("Days", value: PlanText.schedule(plan.schedule, days: plan.days.count))
                        .listRowBackground(Palette.surface1)
                }
                StartDateRow(date: $startOn, note: StartDateRow.note(for: startOn, days: plan.days))
                    .listRowBackground(Palette.surface1)
                if let current {
                    LabeledContent("Replaces") { Text(verbatim: current.name) }
                        .listRowBackground(Palette.surface1)
                }
            } header: {
                SectionLabel("When")
            } footer: {
                Text(footer)
            }
            Section(label: "Days") {
                ForEach(Array(plan.days.enumerated()), id: \.element.id) { index, day in
                    DayRow(day: day, place: index + 1).listRowBackground(Palette.surface1)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .titleOnScroll(draft.displayName, after: 72)
        .background(Palette.bg)
        .scrollEdgeEffectStyle(.hard, for: .bottom)
        .onChange(of: draft.plan, initial: true) { fit = ProgramFit.findings(draft.plan, in: context) }
        .onChange(of: connections, initial: true) {
            askChoice = AskAIChoice(connections: connections, remembered: nil)
        }
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(saveTitle, detail: nil) { onSave(startOn) }
                .disabled(!draft.isFilled)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    /// "Step 3 of 3 · Review", the program's name as the title, then three figures.
    private var overviewSection: some View {
        let plan = draft.plan
        return Section {
            FigureRow {
                StatFigure("Weeks", value: "\(plan.weeks)")
                StatFigure("Sets a week", value: "\(plan.days.reduce(0) { $0 + PlanText.sets(in: $1) })")
                StatFigure("Per workout", value: "~\(averageMinutes)", unit: "min")
            }
            .padding(.vertical, Space.s1)
        } header: {
            SceneCard(
                plan.leadLift ?? draft.goal.liftID, title: Text(verbatim: draft.displayName),
                detail: Text(verbatim: "\(label)\n\(subtitle)")
            )
            .padding(.bottom, Space.s3)
            .listRowInsets(EdgeInsets())
        }
    }

    /// The fit check heads the review, as on every program review.
    private var fitSection: some View {
        Section {
            let rows = fit.map(\.row.card)
            ForEach(FitCheckCard.shown(rows), id: \.self) { index in
                FitCheckRow(rows[index], onFix: draft.fixing(fit[index])).listRowBackground(Palette.surface1)
            }
            let fitting = fit.filter { $0.row.status == .ok }.map(\.row.card)
            if !fitting.isEmpty { FitCheckFold(fitting).listRowBackground(Palette.surface1) }
        } header: {
            SectionLabel(verbatim: "Fit check · \(fit.headline)")
        } footer: {
            if fit.contains(where: { $0.row.status == .fix }) { Text("You can still start it as is.") }
        }
    }

    private var current: Program? {
        programs.first { $0.status == .active }
    }

    /// "Muscle · 8 weeks · Add reps, then weight".
    private var subtitle: String {
        let goal = draft.goal.rawValue.prefix(1).uppercased() + draft.goal.rawValue.dropFirst()
        return "\(goal) · \(draft.plan.weeks) weeks · \(PlanText.progression(draft.plan.progression))"
    }

    private var averageMinutes: Int {
        let days = draft.plan.days
        guard !days.isEmpty else { return 0 }
        let total = days.reduce(0) { $0 + PlanText.minutes($1) }
        return total / days.count
    }

    private var saveTitle: String {
        if Calendar.current.isDateInToday(startOn) { return "Save and start today" }
        return "Save and start \(startOn.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))"
    }

    private var footer: String {
        let replaced = current.map { StartDateRow.replaced($0, by: startOn) + " " } ?? ""
        return replaced + Self.aiFooter(askChoice)
    }

    /// Who can read the program once saved: the connected AIs by name.
    static func aiFooter(_ choice: AskAIChoice) -> String {
        let after = String(localized: "Programs always wait for you.")
        guard let names = choice.allNames else {
            return String(localized: "A connected AI can propose changes as drafts.")
                + " " + after
        }
        return String(localized: "\(names) can read this program once it's saved, and propose changes as drafts.")
            + " " + after
    }
}
