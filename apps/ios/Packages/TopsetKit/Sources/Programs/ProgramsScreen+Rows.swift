import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// The Train tab's rows under Lifting, its cardio, and its + menu.
extension ProgramsScreen {
    /// Makes the program the last 4 weeks make, off the main actor, by the
    /// lifter's goal and experience, ready before From your last 4
    /// weeks can be tapped.
    /// Coming back to Train with nothing saved since keeps the one already made.
    func makeHistoryPlan() async {
        let mark = PhoneMark(LocalDate.string(for: .now))
        guard mark != historyPlanMark else { return }
        let athlete = Profile(context: context).current()
        historyPlan = await ProgramFromHistory.plan(
            in: context.container, goal: athlete?.goal ?? .general,
            experience: athlete?.experience ?? .intermediate)
        if !Task.isCancelled { historyPlanMark = mark }
    }

    /// Waiting on you: drafts from the lifter's AI.
    @ViewBuilder var drafted: some View {
        if !waiting.isEmpty {
            TitledListSection("Waiting on you") {
                ForEach(waiting) { proposal in
                    ProposalRow(proposal: proposal) { onRoute(.review(proposalID: proposal.id)) }
                }
            }
        }
    }

    private var waiting: [Proposal] {
        let now = Date.now
        return proposals.filter { $0.isPending(now: now) }
    }

    /// Changes when a workout is saved or edited, or the day turns. Plain
    /// numbers and ids, so comparing it on each draw formats nothing.
    private var cardioMark: CardioTargetSection.Mark {
        .init(
            workouts: recent.count, newest: recent.first?.id, revs: recent.reduce(0) { $0 + $1.rev },
            today: Calendar.current.startOfDay(for: .now))
    }

    /// Cardio: a weekly target, the last two kinds in one tap, and every kind behind All cardio.
    var cardio: some View {
        TitledListSection("Cardio") {
            Button("All cardio") { onRoute(.trackRun) }
        } content: {
            VStack(spacing: Space.s3) {
                CardioTargetSection(mark: cardioMark) { path.append(ProgramsPath.cardioTarget) }
                CardioTiles { onRoute(.startCardio($0)) }
            }
        }
    }

    /// The program that takes over next, under the one running until then.
    @ViewBuilder var upNext: some View {
        if let next = programs.first(where: { $0.status == .waiting }), let calendar = next.calendar {
            Section {
                NavigationLink(value: next) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: next.name).foregroundStyle(Palette.ink)
                            Text(verbatim: ProgramCard.eyebrow(calendar))
                                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        }
                    } icon: {
                        RowIcon("calendar")
                    }
                }
                .listRowBackground(Palette.surface1)
            }
        }
    }

    /// New programs closed before they were finished: a tap goes on where the days are, a swipe deletes one.
    @ViewBuilder var drafts: some View {
        if !unfinished.isEmpty {
            Section {
                ForEach(unfinished) { kept in
                    Button {
                        continuing = kept
                    } label: {
                        HStack {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: kept.plan.name).foregroundStyle(Palette.ink)
                                    Text(verbatim: Self.left(in: kept.plan))
                                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                                }
                            } icon: {
                                RowIcon("square.and.pencil")
                            }
                            Spacer(minLength: Space.s2)
                            Chevron()
                        }
                        .contentShape(.rect)
                    }
                    .listRowBackground(Palette.surface1)
                }
                .onDelete { offsets in
                    for kept in offsets.map({ unfinished[$0] }) {
                        KeptPlan.forget(kept.id)
                        toast = .undo(String(localized: "\(kept.plan.name) deleted")) { kept.keep() }
                    }
                }
            }
        }
    }

    /// "Draft · 2 of 4 days filled", or "Draft · ready to start" once every day has a lift.
    static func left(in plan: ProgramSpec) -> String {
        let filled = plan.days.count { !$0.prescriptions.isEmpty }
        guard filled < plan.days.count else { return String(localized: "Draft · ready to start") }
        return String(localized: "Draft · \(filled) of \(plan.days.count) days filled")
    }

    /// The shelves of ready-made programs with none running, an empty workout beside one that is, and
    /// All programs once there is one the card doesn't show. The change log is in a program's ⋯.
    @ViewBuilder var others: some View {
        let hasLibrary = programs.count > 1 || (current == nil && !programs.isEmpty)
        let hasEmpty = current != nil && running.isEmpty
        if hasEmpty || hasLibrary || current == nil {
            Section {
                if current == nil { readyMade.listRowBackground(Palette.surface1) }
                if hasEmpty {
                    Button {
                        onRoute(.startWorkout)
                    } label: {
                        HStack {
                            Label {
                                Text("Empty workout").foregroundStyle(Palette.ink)
                            } icon: {
                                RowIcon("plus")
                            }
                            Spacer(minLength: Space.s2)
                            Chevron()
                        }
                        .contentShape(.rect)
                    }
                    .listRowBackground(Palette.surface1)
                }
                if hasLibrary { library.listRowBackground(Palette.surface1) }
            }
        }
    }

    private var readyMade: some View {
        Button {
            newProgram = .readyMade
        } label: {
            HStack {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ready-made programs").foregroundStyle(Palette.ink)
                        Text("\(ReadyProgram.all.count), by what you want or have")
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                } icon: {
                    RowIcon("books.vertical")
                }
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .contentShape(.rect)
        }
    }

    private var library: some View {
        NavigationLink(value: ProgramsPath.library) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("All programs")
                    if let summary = Self.librarySummary(programs) {
                        Text(verbatim: summary).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            } icon: {
                RowIcon("list.bullet.rectangle")
            }
        }
    }

    /// + in the bar, a menu of the ways to start a program, and the one place that
    /// offers an AI to a lifter who has none connected.
    var newProgramMenu: some View {
        Menu {
            Button("Find my program", systemImage: "wand.and.stars") { newProgram = .forMe }
            Button("Ready-made programs", systemImage: "books.vertical") { newProgram = .readyMade }
            if historyPlan != nil {
                Button("From your last 4 weeks", systemImage: "clock.arrow.circlepath") { newProgram = .fromHistory }
            }
            Button("Build it yourself", systemImage: "square.and.pencil") { newProgram = .build }
            if !programs.isEmpty {
                Button("Copy a program", systemImage: "doc.on.doc") { newProgram = .copy }
            }
            Button("Ask your AI", systemImage: "sparkles") { newProgram = .ask }
            Button("Bring in a coach's program", systemImage: "doc.viewfinder") { newProgram = .coachProgram }
            if offersMaxDay {
                Section { Button("Max day", systemImage: "flag") { onRoute(.maxDay) } }
            }
        } label: {
            Label("New program", systemImage: "plus").labelStyle(.iconOnly)
        }
    }

    /// "Test starts Monday" for one program about to start, or
    /// "1 running · 3 finished" once there are several.
    static func librarySummary(_ programs: [Program], now: Date = .now) -> String? {
        let active = programs.first { $0.status == .active }
        let finished = programs.count { !$0.isInUse }
        if let active, let calendar = active.calendar, !calendar.hasStarted(now: now), finished == 0 {
            return "\(active.name) starts \(calendar.firstDay.formatted(.dateTime.weekday(.wide)))"
        }
        guard programs.count > 1 else { return nil }
        guard let active else { return "\(finished) finished" }
        var parts = [active.calendar?.hasStarted(now: now) == false ? "1 starting" : "1 running"]
        if programs.contains(where: { $0.status == .waiting }) { parts.append("1 starting") }
        if finished > 0 { parts.append("\(finished) finished") }
        return parts.joined(separator: " · ")
    }
}
