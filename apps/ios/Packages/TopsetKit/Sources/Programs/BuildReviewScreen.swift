import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Step 3 of building: a lifter for each of its days, its name, already filled in,
/// when it starts and its days, then Save. It starts today when today is one of its days.
struct BuildReviewScreen: View {
    @Bindable var draft: PlanDraft
    /// Find my program skips the basics, so its review offers set days or any days.
    var choosesSchedule = false
    let onSave: (Date) -> Void

    @Query(ProgramQuery.all()) private var programs: [Program]
    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    @State private var startOn: Date
    /// The plan's fit check, worked out when the plan changes.
    @State private var fit: [ProgramFit.Finding] = []
    /// The connected AIs the footer names, worked out when they change.
    @State private var askChoice = AskAIChoice(connections: [], remembered: nil)

    init(
        draft: PlanDraft, choosesSchedule: Bool = false, startOn: Date? = nil,
        onSave: @escaping (Date) -> Void
    ) {
        self.draft = draft
        self.choosesSchedule = choosesSchedule
        self.onSave = onSave
        _startOn = State(initialValue: startOn ?? ProgramCalendar.defaultStart(for: draft.plan.days))
    }

    var body: some View {
        let plan = draft.plan
        SkyPage(title: draft.displayName, light: light, spacing: Space.s5) { place in
            PlanSky(plan: plan, title: draft.displayName, place: place, light: light)
        } rest: {
            if !fit.isEmpty { FitCheckCard(rows: fit.map(\.row.card)) { draft.fixing(fit[$0]) } }
            VStack(alignment: .leading, spacing: Space.s2) {
                facts(plan)
                Text(footer).font(.topsetFootnote).foregroundStyle(Palette.ink2).padding(.horizontal, Space.s1)
            }
            VStack(spacing: 0) {
                ForEach(Array(plan.days.enumerated()), id: \.element.id) { index, day in
                    if index > 0 { PageRow.divider }
                    DayRow(day: day, place: index + 1).padding(.horizontal, Space.s4).padding(.vertical, Space.s2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardSurface()
        }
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

    private var light: TrailLight { TrailLight(at: skyTime ?? .now) }

    /// Its name, already filled in, when it runs, and how its weeks change.
    private func facts(_ plan: ProgramSpec) -> some View {
        VStack(spacing: 0) {
            SideBySide {
                Text("Name").font(.topsetBody).foregroundStyle(Palette.ink)
            } trailing: {
                TextField("Name", text: $draft.plan.name, prompt: Text(verbatim: draft.suggestedName))
                    .textInputAutocapitalization(.words)
                    .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.min + Space.s2)
            PageRow.divider
            VStack(alignment: .leading, spacing: Space.s4) {
                if choosesSchedule { SchedulePicker(draft: draft) }
                StartDateRow(date: $startOn, note: StartDateRow.note(for: startOn, days: plan.days))
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            PageRow.divider
            PlanRow("Deload", value: PlanText.deload(plan.deload))
            PageRow.divider
            PlanRow("Each week", value: PlanText.eachWeek(plan))
            if let current {
                PageRow.divider
                PlanRow("Replaces", value: current.name, note: StartDateRow.replaced(current, by: startOn))
            }
        }
        .cardSurface()
    }

    private var current: Program? {
        programs.first { $0.status == .active }
    }

    private var saveTitle: String {
        if Calendar.current.isDateInToday(startOn) { return "Save and start today" }
        return "Save and start \(startOn.formatted(.dateTime.weekday(.wide).day().month(.abbreviated)))"
    }

    private var footer: String {
        let days =
            choosesSchedule && draft.plan.schedule == .anyDays
            ? SchedulePicker.footer(days: draft.plan.days.count) + " " : ""
        return days + Self.aiFooter(askChoice)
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
