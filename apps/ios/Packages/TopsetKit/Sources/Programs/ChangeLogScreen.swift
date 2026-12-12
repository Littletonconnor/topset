import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Who changed what, and when: versions from you and your AI, decisions on
/// drafts, drafts still waiting, and logged workouts. Undo restores the
/// version before by writing a new one.
public struct ChangeLogScreen: View {
    @Environment(\.modelContext) private var context
    @Query(ProgramQuery.changes()) private var changes: [ChangeEntry]
    @Query(ProgramQuery.pendingProposals()) private var proposals: [Proposal]
    @Query(WorkoutQuery.completed()) private var workouts: [Workout]
    @State private var undoing: ChangeEntry?
    @State private var undone = 0
    /// The log by day, built when the queries change rather than on each render.
    @State private var days: [LogDay]?

    public init() {}

    public var body: some View {
        List {
            Section {
                EmptyView()
            } footer: {
                Text("Who changed what, and when. Undo restores the version before.")
            }
            ForEach(days ?? [], id: \.date) { day in
                Section {
                    ForEach(day.lines) { line in
                        LogRow(line: line) { undoing = line.entry }
                            .listRowBackground(Palette.surface1)
                    }
                } header: {
                    SectionLabel(verbatim: header(day.date))
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Change log")
        .overlay {
            if days?.isEmpty == true {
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
        .onChange(of: sources, initial: true) {
            days = LogDay.group(
                changes.map(LogLine.init(entry:))
                    + proposals.filter { $0.isPending(now: .now) }.map(LogLine.init(proposal:))
                    + workouts.prefix(60).map(LogLine.init(workout:)),
                calendar: .current)
        }
    }

    /// What the log is built from: it rebuilds only when one of these moves.
    private var sources: [String] {
        [
            "\(changes.count)", changes.first?.id ?? "", "\(undone)",
            proposals.map(\.id).joined(separator: ","), "\(workouts.count)", workouts.first?.id ?? "",
        ]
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

    private func header(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "Today" }
        if Calendar.current.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}

/// One day of the log: its lines, newest first.
struct LogDay {
    let date: Date
    var lines: [LogLine]

    /// Lines from every source, newest first, by calendar day.
    static func group(_ lines: [LogLine], calendar: Calendar) -> [LogDay] {
        var days: [LogDay] = []
        for line in lines.sorted(by: { $0.at > $1.at }) {
            let day = calendar.startOfDay(for: line.at)
            if days.last?.date == day {
                days[days.count - 1].lines.append(line)
            } else {
                days.append(LogDay(date: day, lines: [line]))
            }
        }
        return days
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

    init(id: String, at: Date, title: String, detail: String, state: Kind, entry: ChangeEntry? = nil) {
        self.id = id
        self.at = at
        self.title = title
        self.detail = detail
        self.state = state
        self.entry = entry
    }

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
