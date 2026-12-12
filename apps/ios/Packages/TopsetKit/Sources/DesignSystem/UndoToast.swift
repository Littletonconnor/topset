import DesignSystem
import SwiftUI

/// "Undone. Saved as version 3." with Redo, for four seconds after an undo;
/// "Saved as version 4." with Undo after a change made from a day.
public struct UndoToast: View {
    public struct Message: Equatable {
        public let id = UUID()
        public let text: String
        public let redo: (() -> Void)?
        /// The button's word: Redo after an undo, Undo after a change.
        public var actionTitle: String

        public init(text: String, redo: (() -> Void)?, actionTitle: String = String(localized: "Redo")) {
            self.text = text
            self.redo = redo
            self.actionTitle = actionTitle
        }

        public static func == (lhs: Message, rhs: Message) -> Bool { lhs.id == rhs.id }
    }

    let message: Message
    let onClose: () -> Void

    public init(message: Message, onClose: @escaping () -> Void) {
        self.message = message
        self.onClose = onClose
    }

    public var body: some View {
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
