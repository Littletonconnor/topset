import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// The Programs tab: the current program, drafts from your AI waiting for a
/// decision, ways to start a new program, and past programs.
public struct ProgramsScreen: View {
    private let onRoute: (ProgramsRoute) -> Void

    @Query(ProgramQuery.all()) private var programs: [Program]
    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    @Binding private var newProgram: ProgramStart?
    @State private var path = NavigationPath()

    /// - Parameter newProgram: the new-program sheet showing, if any. `AppFeature`
    ///   owns it so onboarding's last step can open the builder or Ask your AI.
    public init(newProgram: Binding<ProgramStart?>, onRoute: @escaping (ProgramsRoute) -> Void) {
        _newProgram = newProgram
        self.onRoute = onRoute
    }

    public var body: some View {
        NavigationStack(path: $path) {
            programList
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(Palette.bg)
                .navigationTitle("Programs")
                .navigationDestination(for: Program.self) { ProgramScreen(program: $0, onRoute: onRoute) }
                .navigationDestination(for: ProgramsPath.self) { path in
                    switch path {
                    case .changeLog: ChangeLogScreen()
                    case .reports: ReportsScreen()
                    }
                }
                .toolbar {
                    Menu("New program", systemImage: "plus") {
                        Button("Build it yourself", systemImage: "square.and.pencil") { newProgram = .build }
                        Button("Ask your AI", systemImage: "sparkles") { newProgram = .ask }
                    }
                }
                .sheet(item: $newProgram) { start in
                    NewProgramSheet(start: start)
                }
        }
        .onAppear(perform: openTour)
    }

    /// Debug builds launched with -TopsetScreen programs-<page> open that page.
    private func openTour() {
        switch ScreenTour.page(in: "programs") {
        case "program": if let current { path.append(current) }
        case "build": newProgram = .build
        case "ask": newProgram = .ask
        default: break
        }
    }

    private var programList: some View {
        List {
            if let current {
                Section {
                    NavigationLink(value: current) { CurrentProgramRow(program: current) }
                        .listRowBackground(Palette.surface1)
                }
            }
            if !waiting.isEmpty {
                Section(label: "Waiting for you") {
                    ForEach(waiting) { proposal in
                        ProposalRow(proposal: proposal) { onRoute(.review(proposalID: proposal.id)) }
                            .listRowBackground(Palette.surface1)
                    }
                }
            }
            Section(label: "Start a new program") {
                startRow(
                    "Build it yourself", detail: "Pick days and exercises", systemImage: "square.and.pencil",
                    start: .build)
                startRow(
                    "Ask your AI", detail: "Claude or ChatGPT builds it", systemImage: "sparkles", start: .ask)
            }
            if !past.isEmpty {
                Section(label: "Your programs") {
                    ForEach(past) { program in
                        NavigationLink(value: program) { PastProgramRow(program: program) }
                            .listRowBackground(Palette.surface1)
                    }
                }
            }
            records
        }
    }

    /// Reports and the change log: the program's record, under its plans.
    private var records: some View {
        Section {
            NavigationLink(value: ProgramsPath.reports) {
                Label("Reports", systemImage: "chart.bar.doc.horizontal")
            }
            .listRowBackground(Palette.surface1)
            NavigationLink(value: ProgramsPath.changeLog) {
                Label("Change log", systemImage: "clock.arrow.circlepath")
            }
            .listRowBackground(Palette.surface1)
        } footer: {
            Text("Every week's numbers, your AI's check-ins, and every version, from you or your AI.")
        }
    }

    private var current: Program? {
        programs.first { $0.status == .active }
    }

    private var past: [Program] {
        programs.filter { $0.status != .active }
    }

    private var waiting: [Proposal] {
        let now = Date.now
        return proposals.filter { $0.isPending(now: now) }
    }

    private func startRow(
        _ title: LocalizedStringKey, detail: LocalizedStringKey, systemImage: String, start: ProgramStart
    ) -> some View {
        Button {
            newProgram = start
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            } icon: {
                Image(systemName: systemImage).foregroundStyle(Palette.accentText)
            }
        }
        .listRowBackground(Palette.surface1)
    }
}

/// Screens pushed from the Programs tab that are not a program.
enum ProgramsPath: Hashable {
    case changeLog
    case reports
}

/// The active program: where you are in it and what's next.
private struct CurrentProgramRow: View {
    let program: Program

    var body: some View {
        let plan = program.current?.plan
        let calendar = program.calendar
        VStack(alignment: .leading, spacing: Space.s1) {
            if let calendar {
                SectionLabel(verbatim: "Current · week \(calendar.currentWeek()) of \(calendar.weeks)", accent: true)
            }
            Text(verbatim: program.name).font(.topsetTitle2).foregroundStyle(Palette.ink)
            if let plan {
                Text(verbatim: nextText(plan, calendar: calendar))
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Text(verbatim: program.originText).font(.topsetFootnote).foregroundStyle(Palette.ink3)
        }
        .padding(.vertical, Space.s2)
    }

    /// "4 days a week · next: Push A today".
    private func nextText(_ plan: ProgramSpec, calendar: ProgramCalendar?) -> String {
        let days = "\(plan.days.count) day\(plan.days.count == 1 ? "" : "s") a week"
        guard let calendar, let next = ProgramCalendar.day(for: .now, in: plan.days, calendar: calendar) else {
            return days
        }
        let today = next.weekday == calendar.weekday(of: .now)
        return "\(days) · next: \(next.name)\(today ? " today" : next.weekday.map { " \($0.name)" } ?? "")"
    }
}

/// A draft from an AI, with the one action it needs.
struct ProposalRow: View {
    let proposal: Proposal
    let onReview: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel(verbatim: label, accent: true)
            Text(verbatim: proposal.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text(verbatim: proposal.reason).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
            Button("Review", action: onReview)
                .buttonStyle(.bordered)
                .tint(Palette.accentText)
        }
        .padding(.vertical, Space.s2)
    }

    private var label: String {
        switch proposal.kind {
        case .newProgram: "New program · from \(proposal.authorName) · draft"
        case .programChange: "Change from \(proposal.authorName)"
        case .sessionAdjustment: "Today's workout · from \(proposal.authorName)"
        }
    }
}

/// A finished, replaced or ended program.
private struct PastProgramRow: View {
    let program: Program

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: program.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }

    private var detail: String {
        let weeks = program.current?.plan.weeks ?? 0
        let start = program.calendar?.start.formatted(.dateTime.day().month(.abbreviated)) ?? program.startedOn
        let end = program.endedAt?.formatted(.dateTime.day().month(.abbreviated))
        let span = end.map { "\(start) – \($0)" } ?? "From \(start)"
        let state = program.status == .ended ? "finished" : "replaced"
        return "\(span) · \(weeks) weeks · \(state)"
    }
}

#Preview {
    ProgramsScreen(newProgram: .constant(nil)) { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
