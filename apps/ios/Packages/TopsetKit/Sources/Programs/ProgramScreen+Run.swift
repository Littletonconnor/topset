import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// The parts of a program's screen before it starts and after it ends.
extension ProgramScreen {
    /// "Week 1 starts in 2 days", the weeks to come, and the start date in
    /// the native date picker. Picking a day moves the start at once; picking
    /// today starts it.
    var startCard: some View {
        let start = Binding(
            get: { pickedStart ?? program.calendar?.firstDay ?? .now },
            set: { pickedStart = $0 })
        return VStack(alignment: .leading, spacing: Space.s2) {
            VStack(alignment: .leading, spacing: 0) {
                if let plan = program.current?.plan {
                    ProgramStacks(
                        plan: plan, current: nil, title: countdown,
                        detail: String(localized: "\(weeksAhead(plan)) weeks ahead"), selected: pickedWeek,
                        phases: phases)
                }
                StartDateRow(
                    date: start,
                    note: StartDateRow.note(for: start.wrappedValue, days: program.current?.plan.days ?? [])
                )
                .padding(Space.s4)
            }
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            if program.status == .waiting, let runningProgram {
                Text("\(runningProgram.name) keeps running until then.")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
            }
        }
    }

    /// Every phase's weeks.
    private func weeksAhead(_ plan: ProgramSpec) -> Int { phases?.parts.reduce(0) { $0 + $1.weeks } ?? plan.weeks }

    /// "Week 1 starts in 2 days", or "tomorrow".
    private var countdown: String {
        guard let first = program.calendar?.firstDay else { return "Week 1" }
        let days =
            Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: .now), to: first).day ?? 0
        return days == 1 ? "Week 1 starts tomorrow" : "Week 1 starts in \(days) days"
    }

    /// Workouts done out of planned, weeks run and sets a week, then every version.
    var finishedSection: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            if let run {
                Card {
                    FigureRow {
                        StatFigure("Workouts", value: "\(run.done)", unit: "of \(run.planned)")
                        StatFigure("Weeks", value: "\(run.weeksRun)")
                        StatFigure("Sets a week", value: "\(run.setsAWeek)")
                    }
                }
            }
            Button {
                onOpen(.versions(program))
            } label: {
                HStack(spacing: Space.s3) {
                    RowIcon("clock.arrow.circlepath")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Change log").font(.topsetHeadline).foregroundStyle(Palette.ink)
                        Text(verbatim: versionsLine).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: 0)
                    Chevron()
                }
                .padding(Space.s4)
                .cardSurface()
            }
            .buttonStyle(.plain)
        }
    }

    /// "3 versions".
    private var versionsLine: String {
        let count = program.versions.count
        return count == 1 ? "1 version" : "\(count) versions"
    }

    /// Start while it runs; once it is over, picking it up or running it again.
    @ViewBuilder var dock: some View {
        // Only over the week it starts in: looking ahead or back is not training.
        if isActive, running.isEmpty, week == currentWeek || startsLater, let next = nextDay {
            PrimaryButton("Start \(next.name)", systemImage: "play.fill", detail: nil) {
                onRoute(.startDay(next))
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        } else if !program.isInUse, !isPhaseBehind {
            finishedDock
        }
    }

    /// Stopped with weeks to go: pick up at the week it stopped in, the one blue
    /// action, over starting again from week 1. Finished: run it again, over Copy.
    var finishedDock: some View {
        VStack(spacing: Space.s2) {
            if let resumeAt {
                PrimaryButton("Pick up at week \(resumeAt)", systemImage: "play.fill") { askToResume() }
                    .confirmationDialog(
                        Text(verbatim: "Pick up \(program.name) at week \(resumeAt)?"),
                        isPresented: $confirmingResume, titleVisibility: .visible
                    ) {
                        Button("Pick up at week \(resumeAt)") { resume() }
                    } message: {
                        Text(
                            verbatim: "\(runningProgram?.name ?? "The program running now") stops and keeps its place.")
                    }
                SecondaryButton("Start over from week 1", systemImage: "arrow.counterclockwise") {
                    onRunAgain(program)
                }
            } else {
                PrimaryButton("Run it again", systemImage: "play.fill") { onRunAgain(program) }
                SecondaryButton("Copy into a new program", systemImage: "doc.on.doc") { onCopy(program) }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    /// A stopped or finished program's run and where it picks up, once, never per render.
    func countRun() {
        guard !program.isInUse else {
            run = nil
            resumeAt = nil
            return
        }
        run = ProgramRun.of(program, in: context)
        resumeAt = ProgramBook(context: context).resumeWeek(of: program)
    }

    /// The program running now, which picking this one up stops.
    private var runningProgram: Program? {
        ProgramBook(context: context).activeProgram()
    }

    /// Straight away with nothing running; with another program running, once you say so.
    private func askToResume() {
        if runningProgram == nil {
            resume()
        } else {
            confirmingResume = true
        }
    }

    /// Picks up today at the week it stopped in.
    private func resume() {
        ProgramBook(context: context).resume(program)
    }
}
