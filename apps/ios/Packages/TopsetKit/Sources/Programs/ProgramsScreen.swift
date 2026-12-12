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
    @Query(filter: #Predicate<AIConnection> { $0.revokedAt == nil }) private var connections: [AIConnection]
    @Binding private var newProgram: ProgramStart?
    @State private var path = NavigationPath()
    /// Ask your AI asked for Connect your AI; it opens once the sheet is gone.
    @State private var connectAfterClose = false
    /// Which AIs Ask your AI names, worked out when the connections change.
    @State private var askChoice = AskAIChoice(connections: [], remembered: nil)
    @Environment(\.modelContext) private var context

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
                .navigationDestination(for: Program.self) { program in
                    ProgramScreen(program: program, onRoute: onRoute, onDelete: delete)
                }
                .navigationDestination(for: ProgramsPath.self) { path in
                    switch path {
                    case .reports: ReportsScreen()
                    }
                }
                .toolbar {
                    Menu("New program", systemImage: "plus") {
                        Button("Build it yourself", systemImage: "square.and.pencil") { newProgram = .build }
                        Button("Ask your AI", systemImage: "sparkles") { newProgram = .ask }
                    }
                }
                .sheet(item: $newProgram, onDismiss: openConnectIfAsked) { start in
                    NewProgramSheet(start: start) {
                        connectAfterClose = true
                        newProgram = nil
                    }
                }
        }
        .onAppear(perform: openTour)
        .onChange(of: connections, initial: true) {
            askChoice = AskAIChoice(connections: connections, remembered: nil)
        }
    }

    /// Goes back to the list without animation, then deletes the program, so
    /// no screen draws a deleted row.
    private func delete(_ program: Program) {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) { path = NavigationPath() }
        Task {
            await Task.yield()
            ProgramBook(context: context).delete(program)
        }
    }

    /// "ChatGPT builds it", "Claude or ChatGPT builds it", or "Connect an AI first".
    static func askDetail(_ choice: AskAIChoice) -> String {
        guard let names = choice.names else { return String(localized: "Connect an AI first") }
        return String(localized: "\(names) builds it")
    }

    private func openConnectIfAsked() {
        guard connectAfterClose else { return }
        connectAfterClose = false
        onRoute(.connectAI)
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
                    "Build it yourself", detail: String(localized: "Pick days and exercises"),
                    systemImage: "square.and.pencil",
                    start: .build)
                startRow(
                    "Ask your AI", detail: Self.askDetail(askChoice), systemImage: "sparkles", start: .ask)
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

    /// Reports: the program's record, under its plans.
    private var records: some View {
        Section {
            NavigationLink(value: ProgramsPath.reports) {
                Label {
                    Text("Reports")
                } icon: {
                    RowIcon("chart.bar.doc.horizontal")
                }
            }
            .listRowBackground(Palette.surface1)
        } footer: {
            Text("Every week's numbers and your AI's check-ins.")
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
        _ title: LocalizedStringKey, detail: String, systemImage: String, start: ProgramStart
    ) -> some View {
        Button {
            newProgram = start
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            } icon: {
                RowIcon(systemImage)
            }
        }
        .listRowBackground(Palette.surface1)
    }
}

/// Screens pushed from the Programs tab that are not a program.
enum ProgramsPath: Hashable {
    case reports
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
                .buttonStyle(.pillProminent)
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
