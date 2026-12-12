import DesignSystem
import SwiftUI

/// "Undone. Saved as version 3." with Redo, for four seconds after an undo;
/// "Saved as version 4." with Undo after a change made from a day.
struct UndoToast: View {
    struct Message: Equatable {
        let id = UUID()
        let text: String
        let redo: (() -> Void)?
        /// The button's word: Redo after an undo, Undo after a change.
        var actionTitle = String(localized: "Redo")

        static func == (lhs: Message, rhs: Message) -> Bool { lhs.id == rhs.id }
    }

    let message: Message
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: Space.s3) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.ready).accessibilityHidden(true)
            Text(verbatim: message.text).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
            Spacer(minLength: Space.s2)
            if let redo = message.redo {
                Button(message.actionTitle) {
                    redo()
                    onClose()
                }
                .buttonStyle(.pill)
            }
        }
        .padding(.leading, Space.s5)
        .padding(.trailing, Space.s2)
        .frame(minHeight: HitTarget.gym)
        .glassEffect(.regular, in: .capsule)
        .task(id: message.id) {
            try? await Task.sleep(for: .seconds(4))
            onClose()
        }
        .sensoryFeedback(.success, trigger: message.id)
    }
}
