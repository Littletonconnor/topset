import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A draft's phases, each a tap from its own days. One Accept takes them all.
struct DraftPhases: View {
    let phases: [Phase]
    /// The AI that drafted it: "Claude".
    let author: String

    init(spec: ProgramSpec, author: String) {
        phases = Self.dated(spec)
        self.author = author
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            TitledSection("Phases") {
                VStack(spacing: 0) {
                    ForEach(phases) { phase in
                        if phase.id > 1 { Divider().padding(.leading, PhaseRow.inset) }
                        NavigationLink {
                            DraftPhasePage(phase: phase, author: author)
                        } label: {
                            PhaseRow(
                                phase.name, liftID: phase.plan.leadLift, when: phase.when,
                                work: PlanText.lead(phase.plan.days))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .cardSurface()
            }
            Text("Each phase starts when the one before it ends.")
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }

    /// One phase as the program it becomes, on the day it starts.
    struct Phase: Identifiable {
        /// 1 for the first.
        let id: Int
        let name: String
        let plan: ProgramSpec
        let start: Date

        /// "4 weeks from Mon, Jan 4".
        let when: String
        /// "Jan 4".
        let day: String

        init(id: Int, name: String, plan: ProgramSpec, start: Date) {
            self.id = id
            self.name = name
            self.plan = plan
            self.start = start
            day = start.formatted(.dateTime.month(.abbreviated).day())
            let first = start.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
            when =
                plan.weeks == 1
                ? String(localized: "1 week from \(first)") : String(localized: "\(plan.weeks) weeks from \(first)")
        }
    }

    /// Every phase one after another from the draft's first day, its days keyed so no two rows share an id.
    static func dated(_ spec: ProgramSpec, now: Date = .now) -> [Phase] {
        var start = spec.startOn.flatMap { ProgramBook.date(from: $0) } ?? ProgramCalendar.nextMonday(after: now)
        return spec.phases.enumerated().map { index, phase in
            defer { start = Calendar.current.date(byAdding: .day, value: 7 * phase.weeks, to: start) ?? start }
            var plan = spec.program(of: phase)
            plan.days = PlanKeys.assigningKeys(plan.days)
            return Phase(id: index + 1, name: phase.name, plan: plan, start: start)
        }
    }
}

/// One phase of a draft: how long it is, when it starts, and every day in it.
private struct DraftPhasePage: View {
    let phase: DraftPhases.Phase
    let author: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                ReviewSummary([
                    ReviewSummary.Cell("Weeks", value: "\(phase.plan.weeks)"),
                    ReviewSummary.Cell("Days a week", value: "\(phase.plan.days.count)"),
                    ReviewSummary.Cell("Starts", value: phase.day),
                ])
                NewProgramSummary(plan: phase.plan, author: author)
                PlanReview(from: nil, to: phase.plan) { Catalog.exercise($0)?.input }.sections(newProgram: true)
            }
            .padding(.horizontal, Space.s5)
            .padding(.vertical, Space.s4)
        }
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: phase.name))
    }
}
