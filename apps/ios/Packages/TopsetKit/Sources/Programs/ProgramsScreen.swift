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
    @Binding var newProgram: ProgramStart?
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
                    case .changeLog:
                        ChangeLogScreen(
                            onReview: { onRoute(.review(proposalID: $0)) },
                            onStart: { newProgram = $0 })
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
        case "changelog": path.append(ProgramsPath.changeLog)
        case "reports": path.append(ProgramsPath.reports)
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
                    "Ask your AI", detail: askChoice.buildsDetail, systemImage: "sparkles", start: .ask)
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
}

/// Screens pushed from the Programs tab that are not a program.
enum ProgramsPath: Hashable {
    case reports
    case changeLog
}

#Preview {
    ProgramsScreen(newProgram: .constant(nil)) { _ in }
        .modelContainer(for: TopsetSchemaV1.models, inMemory: true)
}
