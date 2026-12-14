import DesignSystem
import SwiftUI

/// A free-text note on a workout or one exercise, such as "Left shoulder
/// felt off". Your AI reads it with the sets. Saves on Done; Cancel keeps the
/// old note. On a lift, Show every time pins the note to the exercise, so it
/// shows under the lift's name in every workout ("Seat 4, pin 6").
struct NoteSheet: View {
    let initial: String
    var prompt = String(localized: "How did it go?")
    var title = String(localized: "Note")
    /// Whether the sheet has the Show every time switch: a lift's note does,
    /// a workout's doesn't.
    var showsSwitch = false
    /// Where the switch starts.
    var everyTime = false
    /// The text, and whether Show every time is on.
    let onSave: (String, Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var pinned = false
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Space.s3) {
                TextField(prompt, text: $text, axis: .vertical)
                    .font(.topsetBody)
                    .lineLimit(4...12)
                    .focused($focused)
                if showsSwitch {
                    Toggle(isOn: $pinned) {
                        Text("Show every time")
                        Text("On this lift in every workout")
                    }
                }
            }
            .padding(Space.s4)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(Palette.bg)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", role: .confirm) {
                        onSave(text.trimmingCharacters(in: .whitespacesAndNewlines), pinned)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear {
            text = initial
            pinned = everyTime
            focused = true
        }
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        NoteSheet(initial: "Seat 4, pin 6", title: "Leg Press", showsSwitch: true, everyTime: true) { _, _ in }
    }
}
