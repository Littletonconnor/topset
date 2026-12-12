import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// Every version of your programs, who made it, and why. Only program
/// changes: workouts live in History. A draft waiting for you comes first,
/// then the running program's versions as a timeline, drafts you rejected,
/// and earlier programs. Rows carry no buttons: a version opens what it
/// changed, with the one action that undoes it.
public struct ChangeLogScreen: View {
    let onReview: ((String) -> Void)?

    @Environment(\.modelContext) private var context
    @Query(ProgramQuery.all()) private var programs: [Program]
    @Query(ProgramQuery.changes()) private var changes: [ChangeEntry]
    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    @State private var confirming: ChangeEntry?
    @State private var toast: UndoToast.Message?

    /// - Parameter onReview: opens a waiting draft's review.
    public init(onReview: ((String) -> Void)? = nil) {
        self.onReview = onReview
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s6) {
                Text("Every version of your programs, who made it, and why.")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                if isEmpty {
                    empty
                } else {
                    sections
                }
            }
            .padding(.horizontal, Space.s5)
            .padding(.bottom, Space.s8)
        }
        .background(Palette.bg)
        .navigationTitle("Change log")
        .navigationDestination(for: ChangeLogStep.self) { step in
            switch step {
            case .version(let programID, let number):
                if let program = programs.first(where: { $0.id == programID }) {
                    VersionScreen(program: program, number: number) { toast = $0 }
                }
            case .program(let programID):
                if let program = programs.first(where: { $0.id == programID }) {
                    ProgramHistoryScreen(program: program, entries: changes)
                }
            }
        }
        .confirmationDialog(
            confirming.map { Text(verbatim: dialogTitle($0)) } ?? Text(verbatim: ""),
            isPresented: confirmingShown, titleVisibility: .visible, presenting: confirming
        ) { entry in
            Button(entry.action == .proposalRejected ? "Bring it back" : "Undo") {
                ProgramBook(context: context).undo(entry)
            }
            Button("Cancel", role: .cancel) {}
        } message: { entry in
            Text(verbatim: dialogMessage(entry))
        }
        .overlay(alignment: .bottom) {
            if let toast {
                UndoToast(message: toast) { self.toast = nil }
                    .padding(.horizontal, Space.s5)
                    .padding(.bottom, Space.s4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: toast)
    }

    @ViewBuilder
    private var sections: some View {
        if !waiting.isEmpty {
            group("Waiting for you") {
                VStack(spacing: Space.s2) {
                    ForEach(waiting) { proposal in waitingRow(proposal) }
                }
            }
        }
        if let active {
            group("Current program") {
                TimelineCard(program: active, rows: ProgramTimeline(program: active, entries: changes).rows) {
                    entryID in
                    if let entry = changes.first(where: { $0.id == entryID }), entry.isUndoable { confirming = entry }
                }
            }
        }
        if !rejected.isEmpty {
            group("Decisions") {
                card(rejected) { entry in
                    Button {
                        if entry.isUndoable { confirming = entry }
                    } label: {
                        LogLinkRow(
                            symbol: "xmark", title: entry.title,
                            detail:
                                "\(ProgramTimeline.when(entry.at, now: .now, calendar: .current)) · \(entry.detail)",
                            chevron: false)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        if !earlier.isEmpty {
            group("Earlier programs") {
                card(earlier) { program in
                    NavigationLink(value: ChangeLogStep.program(program.id)) {
                        LogLinkRow(symbol: "list.bullet", title: program.name, detail: earlierDetail(program))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var empty: some View {
        ContentUnavailableView {
            Label("No versions yet", systemImage: "clock.arrow.circlepath")
        } description: {
            Text(
                "When you build a program, edit one, or accept a draft from your AI, it shows up here with who made it. You can undo any change."
            )
        }
        .padding(.top, Space.s8)
    }

    private func group(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func card<Item: Identifiable>(_ items: [Item], @ViewBuilder row: @escaping (Item) -> some View)
        -> some View
    {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, 66) }
                row(item)
            }
        }
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
    }

    // MARK: Data

    private var active: Program? { programs.first { $0.status == .active } }
    private var earlier: [Program] {
        programs.filter { $0.status != .active }.sorted { ($0.endedAt ?? $0.updatedAt) > ($1.endedAt ?? $1.updatedAt) }
    }
    private var waiting: [Proposal] { proposals.filter { $0.isPending(now: .now) } }
    private var rejected: [ChangeEntry] {
        Array(changes.filter { $0.action == .proposalRejected && $0.revertedAt == nil }.prefix(10))
    }
    private var isEmpty: Bool { programs.isEmpty && waiting.isEmpty && rejected.isEmpty }

    private var confirmingShown: Binding<Bool> {
        Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } })
    }
}
