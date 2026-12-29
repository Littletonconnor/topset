import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The one program the answers lead to: a lifter for each of its days, when it runs, the week, why it fits, and one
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
    @Environment(\.skyTime) private var skyTime
    /// Worked out when the plan changes, never in `body`.
    @State private var reasons: [ReadyPrograms.Reason] = []
    @State private var toFix: [ProgramFit.Finding] = []
    /// The first lift's weights, in a program by percent.
    @State private var weeks: [ProgramSpec.PercentWeek] = []

    var body: some View {
        SkyPage(title: draft.plan.name, light: light, spacing: Space.s5) { place in
            PlanSky(plan: draft.plan, title: draft.plan.name, place: place, light: light, weeks: weeks)
        } rest: {
            if !draft.plan.percentLifts.isEmpty { maxesSection }
            when
            weekSection
            whySection
            if !toFix.isEmpty {
                TitledSection("Worth a look") {
                    rows(Array(toFix.enumerated()), id: \.offset) { _, finding in
                        FitCheckRow(finding.row.card, onFix: draft.fixing(finding)).padding(.horizontal, Space.s4)
                    }
                }
            }
            VStack(spacing: 0) {
                PageRow("Focus and length", action: onAdjust)
                PageRow.divider
                PageRow("See other programs", action: onOthers)
            }
            .cardSurface()
        }
        .onChange(of: draft.plan, initial: true) { check() }
        .safeAreaBar(edge: .bottom) {
            PrimaryButton(startTitle, detail: nil) { onStart(when.startOn) }
                .disabled(!draft.isComplete || when.isUnsettled)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private var light: TrailLight { TrailLight(at: skyTime ?? .now) }

    /// A card of rows with a line between them.
    private func rows<Item, ID: Hashable>(
        _ items: [Item], id: KeyPath<Item, ID>, @ViewBuilder row: @escaping (Item) -> some View
    ) -> some View {
        VStack(spacing: 0) {
            ForEach(items, id: id) { item in
                if item[keyPath: id] != items.first?[keyPath: id] { PageRow.divider }
                row(item)
            }
        }
        .cardSurface()
    }

    private func footer(_ text: String) -> some View {
        Text(verbatim: text).font(.topsetFootnote).foregroundStyle(Palette.ink2).padding(.horizontal, Space.s1)
    }

    private var maxesSection: some View {
        TitledSection("Your maxes") {
            rows(draft.plan.percentLifts, id: \.self) { lift in
                MaxRow(plan: draft.plan, exerciseID: lift, week: 1) {
                    draft.plan = draft.plan.settingMax($0, of: lift)
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s2)
            }
            footer(String(localized: "The most you could lift once on a normal day. Tap one to change it."))
        }
    }

    private var whySection: some View {
        TitledSection("Why it fits you") {
            rows(reasons, id: \.self) { reason in
                HStack(spacing: Space.s3) {
                    Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.statusUp)
                        .frame(width: 24).inFixedShape()
                        .accessibilityHidden(true)
                    AnswerText(title: reason.title, detail: reason.text)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .accessibilityElement(children: .combine)
            }
            if let after { footer(String(localized: "After this program, \(after) is a good next step.")) }
        }
    }

    private var weekSection: some View {
        TitledSection("Your week") {
            rows(Array(draft.plan.days.enumerated()), id: \.element.id) { index, day in
                Button {
                    onDay(day.dayKey)
                } label: {
                    DayRow(day: day, chevron: true, place: index + 1)
                        .padding(.horizontal, Space.s4)
                        .padding(.vertical, Space.s2)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            if let current { footer(StartDateRow.replaced(current, by: when.startOn)) }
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
