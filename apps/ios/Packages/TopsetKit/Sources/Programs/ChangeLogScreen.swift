import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Who changed what, and when: versions from you and your AI, decisions on
/// drafts, drafts still waiting, and logged workouts. Undo restores the
/// version before by writing a new one.
struct ChangeLogScreen: View {
    @Environment(\.modelContext) private var context
    @Query(ProgramQuery.changes()) private var changes: [ChangeEntry]
    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    @Query(WorkoutQuery.completed()) private var workouts: [Workout]
    @State private var undoing: ChangeEntry?
    @State private var undone = 0

    var body: some View {
        List {
            Section {
                EmptyView()
            } footer: {
                Text("Who changed what, and when. Undo restores the version before.")
            }
            ForEach(days, id: \.date) { day in
                Section {
                    ForEach(day.lines) { line in
                        LogRow(line: line) { undoing = line.entry }
                            .listRowBackground(Palette.surface1)
                    }
                } header: {
                    Text(verbatim: header(day.date))
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Change log")
        .overlay {
            if days.isEmpty {
                ContentUnavailableView(
                    "No changes yet", systemImage: "clock.arrow.circlepath",
                    description: Text("Programs you build and changes your AI proposes show up here."))
            }
        }
        .confirmationDialog(
            undoing?.title ?? "", isPresented: undoingShown, titleVisibility: .visible, presenting: undoing
        ) { entry in
            Button("Undo") {
                ProgramBook(context: context).undo(entry)
                undone += 1
            }
            Button("Cancel", role: .cancel) {}
        } message: { entry in
            Text(verbatim: undoMessage(entry))
        }
        .sensoryFeedback(.success, trigger: undone)
    }

    private var undoingShown: Binding<Bool> {
        Binding(get: { undoing != nil }, set: { if !$0 { undoing = nil } })
    }

    private func undoMessage(_ entry: ChangeEntry) -> String {
        switch entry.action {
        case .versionCreated: "Goes back to version \(entry.beforeVersion ?? 1) by saving it as a new version."
        case .programCreated: "Moves this program to Your programs and brings back the one it replaced."
        case .proposalRejected: "The draft waits for you again, if it hasn't expired."
        default: ""
        }
    }

    /// Changes, waiting drafts and workouts, newest first, by day.
    private var days: [(date: Date, lines: [LogLine])] {
        let now = Date.now
        var lines: [LogLine] = changes.map(LogLine.init(entry:))
        lines += proposals.filter { $0.isPending(now: now) }.map(LogLine.init(proposal:))
        lines += workouts.prefix(60).map(LogLine.init(workout:))
        lines.sort { $0.at > $1.at }
        let calendar = Calendar.current
        var days: [(date: Date, lines: [LogLine])] = []
        for line in lines {
            let day = calendar.startOfDay(for: line.at)
            if let index = days.firstIndex(where: { $0.date == day }) {
                days[index].lines.append(line)
            } else {
                days.append((day, [line]))
            }
        }
        return days
    }

    private func header(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "Today" }
        if Calendar.current.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}

/// One line of the log, whatever it came from.
struct LogLine: Identifiable {
    enum Kind {
        case undoable
        case undone
        case waiting
        case plain
    }

    let id: String
    let at: Date
    let title: String
    let detail: String
    let state: Kind
    let entry: ChangeEntry?

    init(entry: ChangeEntry) {
        id = entry.id
        at = entry.at
        title = entry.title
        detail = entry.detail
        state = entry.revertedAt != nil ? .undone : (entry.isUndoable ? .undoable : .plain)
        self.entry = entry
    }

    init(proposal: Proposal) {
        id = proposal.id
        at = proposal.createdAt
        title = "\(proposal.authorName) proposed a \(proposal.kind == .newProgram ? "program" : "change")"
        detail = proposal.title
        state = .waiting
        entry = nil
    }

    init(workout: Workout) {
        let figures = WorkoutQuery.figures(of: workout)
        id = workout.id
        at = workout.startedAt
        title = "You logged \(workout.name)"
        detail = "\(figures.workingSets) sets · \(FigureText.tonnage(figures.tonnageLb)) lb"
        state = .plain
        entry = nil
    }
}

private struct LogRow: View {
    let line: LogLine
    let onUndo: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: line.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: line.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            switch line.state {
            case .undoable:
                Button("Undo", action: onUndo)
                    .buttonStyle(.bordered)
                    .tint(Palette.accentText)
            case .undone:
                Text("Undone").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink3)
            case .waiting:
                Text("Waiting").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.caution)
            case .plain:
                EmptyView()
            }
        }
        .padding(.vertical, Space.s1)
    }
}
