import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The one program the answers lead to: why it fits, the week, and one button
/// that starts it. A day opens its lifts, each with its reason.
struct ReadyProgramScreen: View {
    let ready: ReadyProgram
    let draft: PlanDraft
    let input: ReadyProgram.Input
    /// The program a new lifter asked for, to do after First Full Body.
    let after: String?
    let onDay: (String) -> Void
    let onAdjust: () -> Void
    let onOthers: () -> Void
    let onStart: (Date) -> Void

    @Query(ProgramQuery.all()) private var programs: [Program]
    @Environment(\.modelContext) private var context
    /// Worked out when the plan changes, never in `body`.
    @State private var reasons: [ReadyPrograms.Reason] = []
    @State private var toFix: [FitCheckCard.Row] = []

    var body: some View {
        List {
            whySection
            if !toFix.isEmpty {
                Section(label: "Worth a look") {
                    ForEach(Array(toFix.enumerated()), id: \.offset) { _, row in
                        FitCheckRow(row).listRowBackground(Palette.surface1)
                    }
                }
            }
            weekSection
            Section {
                Button(action: onAdjust) {
                    Label("Focus and length", systemImage: "slider.horizontal.3")
                }
                .listRowBackground(Palette.surface1)
                Button(action: onOthers) {
                    Label("See other programs", systemImage: "list.bullet.rectangle")
                }
                .listRowBackground(Palette.surface1)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .titleOnScroll(draft.plan.name, after: 72)
        .scrollEdgeEffectStyle(.hard, for: .bottom)
        .onChange(of: draft.plan, initial: true) { check() }
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(startTitle, detail: nil) { onStart(startOn) }
                .disabled(!draft.isComplete)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private var whySection: some View {
        Section {
            ForEach(reasons, id: \.self) { reason in
                Label {
                    AnswerText(title: reason.title, detail: reason.text)
                } icon: {
                    Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.statusUp)
                }
                .padding(.vertical, Space.s1)
                .accessibilityElement(children: .combine)
                .listRowBackground(Palette.surface1)
            }
        } header: {
            VStack(alignment: .leading, spacing: Space.s1) {
                Text(verbatim: draft.plan.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: ReadyProgram.line(draft.plan)).font(.topsetCallout).foregroundStyle(Palette.ink2)
                SectionLabel("Why it fits you").padding(.top, Space.s4)
            }
            .textCase(nil)
            .padding(.bottom, Space.s2)
            .listRowInsets(EdgeInsets())
        } footer: {
            if let after { Text("After this block, \(after) is a good next step.") }
        }
    }

    private var weekSection: some View {
        Section {
            ForEach(draft.plan.days) { day in
                Button {
                    onDay(day.dayKey)
                } label: {
                    DayRow(day: day, chevron: true).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .listRowBackground(Palette.surface1)
            }
        } header: {
            SectionLabel("Your week")
        } footer: {
            if let current { Text("\(current.name) moves to All programs.") }
        }
    }

    private func check() {
        reasons = ready.reasons(for: draft.plan, input: input)
        // Two days give fewer sets than the usual range by design, and the reasons say so.
        let isShortWeek = draft.plan.days.count <= 2
        toFix = ProgramFit.check(draft.plan, in: context).rows
            .filter { $0.status == .fix && !(isShortWeek && $0.check == .volume) }.map(\.card)
    }

    private var current: Program? { programs.first { $0.status == .active } }

    private var startOn: Date { ProgramCalendar.defaultStart(for: draft.plan.days) }

    private var startTitle: String {
        if Calendar.current.isDateInToday(startOn) { return String(localized: "Start today") }
        return String(localized: "Start \(startOn.formatted(.dateTime.weekday(.wide)))")
    }
}
