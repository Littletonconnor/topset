import Store
import SwiftUI

/// One more move in a HIIT workout that is under way: type it, tap its picture, spin its weight and time.
struct AddMoveSheet: View {
    let onAdd: (HIITMove) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var path: [MovePick] = []

    var body: some View {
        NavigationStack(path: $path) {
            MovePicker { path.append($0) }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
                .navigationDestination(for: MovePick.self) { pick in
                    MoveWheelsScreen(pick) { move in
                        onAdd(move)
                        dismiss()
                    }
                }
        }
    }
}
