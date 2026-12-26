import DesignSystem
import Foundation
import Store
import SwiftUI

/// How the new-program sheet ends: started, kept for later or deleted.
extension NewProgramSheet {
    var closeButton: some View {
        Button(role: .close, action: askOrClose)
            .confirmationDialog(
                "Finish this later?", isPresented: $confirmingClose, titleVisibility: .visible
            ) {
                Button("Save draft", action: keepAndClose)
                Button("Delete draft", role: .destructive, action: forgetAndClose)
                Button("Keep editing", role: .cancel) {}
            }
    }

    func save(_ startOn: Date) {
        guard let draft else { return }
        draft.nameIfBlank()
        ProgramBook(context: context).start(draft.plan, startOn: startOn)
        forgetAndClose()
    }

    var keptID: String { kept?.id ?? newID }

    /// Asks first when lifts were picked or changed.
    private func askOrClose() {
        if draft?.hasNewWork ?? false { confirmingClose = true } else { keepAndClose() }
    }

    private func keepAndClose() {
        draft?.keep(as: keptID)
        dismiss()
    }

    private func forgetAndClose() {
        isDone = true
        KeptPlan.forget(keptID)
        dismiss()
    }
}
