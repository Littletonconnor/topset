import DesignSystem
import SwiftUI

/// A free-text note on a workout or one exercise, such as "Left shoulder
/// felt off". Your AI reads it with the sets. Saves on Done; Cancel keeps the
/// old note.
struct NoteSheet: View {
    let initial: String
    var prompt = String(localized: "How did it go?")
    let onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            TextField(prompt, text: $text, axis: .vertical)
                .font(.topsetBody)
                .lineLimit(4...12)
                .focused($focused)
                .padding(Space.s4)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(Palette.bg)
                .navigationTitle("Note")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", role: .cancel) { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done", role: .confirm) {
                            onSave(text.trimmingCharacters(in: .whitespacesAndNewlines))
                            dismiss()
                        }
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .onAppear {
            text = initial
            focused = true
        }
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        NoteSheet(initial: "") { _ in }
    }
}
