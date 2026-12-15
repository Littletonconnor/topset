import SwiftUI

/// "Remove the superset's lifts?", put on the superset's ⋯ so iOS draws it
/// from there.
struct RemoveSupersetDialog: ViewModifier {
    @Binding var isPresented: Bool
    let onRemove: () -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog(
            "Remove the superset's lifts?", isPresented: $isPresented, titleVisibility: .visible
        ) {
            Button("Remove from today", role: .destructive, action: onRemove)
        } message: {
            Text("Their logged sets go with them. Your program stays the same.")
        }
    }
}
