import DesignSystem
import Store
import SwiftUI

extension ProgramScreen {
    /// What the ⋯ menu holds.
    @ViewBuilder var moreActions: some View {
        if isActive {
            if !connections.isEmpty {
                Button("Ask your AI to change it", systemImage: "sparkles") {
                    asking = .program(programID: program.id)
                }
            }
            if !startsLater {
                Button("Stop program", systemImage: "stop.circle") {
                    ProgramBook(context: context).stop(program)
                }
            }
        }
        if !isPhaseAhead { StopTogetherButton(program: program) { confirmingAlone = true } }
        Button("Change log", systemImage: "clock.arrow.circlepath") { onOpen(.changeLog) }
        Button("Copy into a new program", systemImage: "doc.on.doc") { onCopy(program) }
        Button(isPhaseAhead ? "Delete phase" : "Delete program", systemImage: "trash", role: .destructive) {
            confirmingDelete = true
        }
    }
}
