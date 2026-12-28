import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The one program the answers lead to: its block as stacks of plates, when it runs, the week, why it fits, and one
/// button that starts it. A day opens its lifts, each with its reason.
struct ReadyProgramScreen: View {
    let ready: ReadyProgram
    let draft: PlanDraft
    let input: ReadyProgram.Input
    /// The program a new lifter asked for, to do after First Full Body.
    let after: String?
    let when: ReadyWhenSection
    let onDay: (String) -> Void
    let onAdjust: () -> Void
    let onOthers: () -> Void
    let onStart: (Date) -> Void

    @Query(ProgramQuery.all()) private var programs: [Program]
    @Environment(\.modelContext) private var context
    /// Worked out when the plan changes, never in `body`.
    @State private var reasons: [ReadyPrograms.Reason] = []
    @State private var toFix: [ProgramFit.Finding] = []
    /// The first lift's weights, in a program by percent.
    @State private var weeks: [ProgramSpec.PercentWeek] = []

    var body: some View {
        List {
            picture
            if !draft.plan.percentLifts.isEmpty { maxesSection }
            when
            weekSection
            whySection
            if !toFix.isEmpty {
                Section(label: "Worth a look") {
                    ForEach(Array(toFix.enumerated()), id: \.offset) { _, finding in
                        FitCheckRow(finding.row.card, onFix: draft.fixing(finding))
                            .listRowBackground(Palette.surface1)
                    }
                }
            }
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
        .titleOnScroll(draft.plan.name, after: 48)
        .scrollEdgeEffectStyle(.hard, for: .bottom)
        .onChange(of: draft.plan, initial: true) { check() }
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(startTitle, detail: nil) { onStart(when.startOn) }
                .disabled(!draft.isComplete || when.isUnsettled)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    /// The block as plates; for one by percent, its first lift's next four weights once its max is known.
    private var picture: some View {
        Section {
            VStack(alignment: .leading, spacing: Space.s2) {
                if let lift = draft.plan.percentLifts.first, !weeks.isEmpty {
                    Text(verbatim: draft.plan.name).font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: ReadyProgram.line(draft.plan)).font(.topsetBody).foregroundStyle(Palette.ink2)
                    PercentWeeks(lift, weeks: weeks).clipShape(.rect(cornerRadius: Radius.xl))
                } else {
                    ProgramStacks(
                        plan: draft.plan, current: nil, title: draft.plan.name, detail: ReadyProgram.line(draft.plan)
                    )
                    .clipShape(.rect(cornerRadius: Radius.xl))
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private var maxesSection: some View {
        Section {
            ForEach(draft.plan.percentLifts, id: \.self) { lift in
                MaxRow(plan: draft.plan, exerciseID: lift, week: 1) {
                    draft.plan = draft.plan.settingMax($0, of: lift)
                }
                .listRowBackground(Palette.surface1)
            }
        } header: {
            SectionLabel("Your maxes")
        } footer: {
            Text("The most you could lift once on a normal day. Tap one to change it.")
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
            SectionLabel("Why it fits you")
        } footer: {
            if let after { Text("After this program, \(after) is a good next step.") }
        }
    }

    private var weekSection: some View {
        Section {
            ForEach(Array(draft.plan.days.enumerated()), id: \.element.id) { index, day in
                Button {
                    onDay(day.dayKey)
                } label: {
                    DayRow(day: day, chevron: true, place: index + 1).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .listRowBackground(Palette.surface1)
            }
        } header: {
            SectionLabel("Your week")
        } footer: {
            if let current { Text(verbatim: StartDateRow.replaced(current, by: when.startOn)) }
        }
    }

    private func check() {
        weeks =
            draft.plan.percentLifts.first.map {
                draft.plan.percentWeeks(of: $0, in: 1, gym: Profile(context: context).gym)
            } ?? []
        reasons = ready.reasons(for: draft.plan, input: input)
        let chosen = ready.program.onPurpose(days: draft.plan.days.count)
        toFix = ProgramFit.findings(draft.plan, in: context)
            .filter { $0.row.status == .fix && !chosen.contains($0.row.check) }
    }

    private var current: Program? { programs.first { $0.status == .active } }

    private var startTitle: String { Self.startTitle(when.startOn) }

    /// "Start today", "Start Wednesday", or "Start Mon, Jan 11" from a week away.
    static func startTitle(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let days = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)
        ).day
        switch days ?? 0 {
        case ...0: return String(localized: "Start today")
        case 1..<7: return String(localized: "Start \(date.formatted(.dateTime.weekday(.wide)))")
        default: return String(localized: "Start \(date.formatted(.dateTime.weekday().month().day()))")
        }
    }
}
