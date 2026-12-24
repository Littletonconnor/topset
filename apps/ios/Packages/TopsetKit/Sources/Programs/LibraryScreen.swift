import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// All programs: the one running or starting, then stopped ones that can pick
/// up where they left off, then finished ones with their dates and how many
/// workouts you did. Press and hold a program to stop it, pick it up again,
/// run it again, copy, rename or delete it; swipe one that isn't running to
/// delete it, with Undo until the toast goes.
struct LibraryScreen: View {
    let onCopy: (Program) -> Void
    let onRunAgain: (Program) -> Void
    let onDelete: (Program) -> Void

    @Query(ProgramQuery.all()) private var programs: [Program]
    @Environment(\.modelContext) private var context
    @State private var runs: [String: ProgramRun] = [:]
    /// The week each stopped program picks up at.
    @State private var resumeAt: [String: Int] = [:]
    @State private var renaming: Program?
    @State private var newName = ""
    @State private var deleting: Program?
    /// Swiped away, kept until its Undo goes.
    @State private var pending: Program?
    @State private var toast: ToastMessage?

    var body: some View {
        List {
            let active = programs.filter { $0.status == .active }
            if let lead = active.first ?? programs.first {
                SceneSection(
                    SceneCard(
                        lead.current?.plan.leadLift ?? "back-squat",
                        title: Text("^[\(programs.count) program](inflect: true)"),
                        detail: Text("Run any of them again.")))
            }
            if let current = active.first {
                Section(label: current.calendar?.hasStarted() == false ? "Starts soon" : "Running") {
                    row(current)
                }
            }
            if let next = programs.first(where: { $0.status == .waiting }) {
                Section(label: "Starts soon") { row(next) }
            }
            let others = programs.filter { !$0.isInUse && $0.id != pending?.id }
            let stopped = others.filter { resumeAt[$0.id] != nil }
            let finished = others.filter { resumeAt[$0.id] == nil }
            if !stopped.isEmpty {
                Section {
                    ForEach(stopped) { row($0) }
                } header: {
                    SectionLabel("Stopped")
                } footer: {
                    if finished.isEmpty { footer }
                }
            }
            if !finished.isEmpty {
                Section {
                    ForEach(finished) { row($0) }
                } header: {
                    SectionLabel("Finished")
                } footer: {
                    footer
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("All programs")
        .toast($toast) { commitDelete() }
        .onDisappear { commitDelete() }
        .onAppear(perform: count)
        .onChange(of: programs.map(\.status)) { count() }
        .alert("Rename program", isPresented: renameShown) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) {}
            Button("Rename") {
                if let renaming { ProgramBook(context: context).rename(renaming, to: newName) }
            }
        }
    }

    private func row(_ program: Program) -> some View {
        NavigationLink(value: program) {
            LibraryRow(program: program, run: runs[program.id])
        }
        .listRowBackground(Palette.surface1)
        .swipeActions(edge: .trailing) {
            if !program.isInUse {
                Button("Delete", systemImage: "trash", role: .destructive) { deleteWithUndo(program) }
            }
        }
        .contextMenu {
            if program.isInUse {
                if program.status == .active, program.calendar?.hasStarted() == true {
                    Button("Stop program", systemImage: "stop.circle") { ProgramBook(context: context).stop(program) }
                }
            } else if let week = resumeAt[program.id] {
                Button("Pick up at week \(week)", systemImage: "play") { ProgramBook(context: context).resume(program) }
                Button("Start over from week 1", systemImage: "arrow.counterclockwise") { onRunAgain(program) }
            } else {
                Button("Run it again", systemImage: "play") { onRunAgain(program) }
            }
            Button("Copy into a new program", systemImage: "doc.on.doc") { onCopy(program) }
            Button("Rename", systemImage: "pencil") {
                newName = program.name
                renaming = program
            }
            Divider()
            Button("Delete", systemImage: "trash", role: .destructive) { deleting = program }
        }
        // On the row that was pressed, so iOS points the dialog at it.
        .confirmationDialog(
            Text(verbatim: "Delete \(program.name)?"), isPresented: deleteShown(program), titleVisibility: .visible
        ) {
            Button("Delete program", role: .destructive) { onDelete(program) }
        } message: {
            Text("Its versions go too. Workouts you logged on it stay in History.")
        }
    }

    /// Off the list at once, with Undo; the program goes when the toast does.
    private func deleteWithUndo(_ program: Program) {
        commitDelete()
        pending = program
        toast = .undo(String(localized: "\(program.name) deleted")) { pending = nil }
    }

    private func commitDelete() {
        guard let program = pending else { return }
        pending = nil
        ProgramBook(context: context).delete(program)
    }

    private var footer: some View {
        Text("Touch and hold a program to pick it up, run it again, copy or rename it. Swipe to delete.")
    }

    /// One count per program when the list opens or one stops or starts, never per render.
    private func count() {
        let book = ProgramBook(context: context)
        var counted: [String: ProgramRun] = [:]
        var weeks: [String: Int] = [:]
        for program in programs {
            counted[program.id] = ProgramRun.of(program, in: context)
            weeks[program.id] = book.resumeWeek(of: program)
        }
        runs = counted
        resumeAt = weeks
    }

    private var renameShown: Binding<Bool> {
        Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })
    }

    private func deleteShown(_ program: Program) -> Binding<Bool> {
        Binding(get: { deleting?.id == program.id }, set: { if !$0 { deleting = nil } })
    }
}
