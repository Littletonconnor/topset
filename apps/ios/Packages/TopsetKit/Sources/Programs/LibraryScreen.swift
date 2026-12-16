import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// All programs: the one running or starting, then finished ones with their
/// dates and how many workouts you did. Press and hold a program to run it
/// again, copy, rename or delete it.
struct LibraryScreen: View {
    let onCopy: (Program) -> Void
    let onRunAgain: (Program) -> Void
    let onDelete: (Program) -> Void

    @Query(ProgramQuery.all()) private var programs: [Program]
    @Environment(\.modelContext) private var context
    @State private var runs: [String: ProgramRun] = [:]
    @State private var renaming: Program?
    @State private var newName = ""
    @State private var deleting: Program?

    var body: some View {
        List {
            let active = programs.filter { $0.status == .active }
            if let current = active.first {
                Section(label: current.calendar?.hasStarted() == false ? "Starts soon" : "Running") {
                    row(current)
                }
            }
            let finished = programs.filter { $0.status != .active }
            if !finished.isEmpty {
                Section {
                    ForEach(finished) { row($0) }
                } header: {
                    SectionLabel("Finished")
                } footer: {
                    Text("Touch and hold a program to run it again, copy, rename or delete it.")
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("All programs")
        .onAppear(perform: count)
        .onChange(of: programs.count) { count() }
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
        .contextMenu {
            if program.status != .active {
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

    /// One count per program when the list opens, never per render.
    private func count() {
        var counted: [String: ProgramRun] = [:]
        for program in programs { counted[program.id] = ProgramRun.of(program, in: context) }
        runs = counted
    }

    private var renameShown: Binding<Bool> {
        Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })
    }

    private func deleteShown(_ program: Program) -> Binding<Bool> {
        Binding(get: { deleting?.id == program.id }, set: { if !$0 { deleting = nil } })
    }
}
