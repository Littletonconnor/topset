import DesignSystem
import SwiftUI

/// Rejecting a draft asks once, in a plain iOS form: Cancel and Reject in the
/// bar, a reason the AI reads the next time it looks at your training (one
/// row with a check mark, a line of your own, or nothing).
struct RejectSheet: View {
    let authorName: String
    let onReject: (String?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var chosen: String?
    @State private var note = ""

    static let reasons = ["Too many sets", "Too heavy", "Too light", "Keep my exercises", "Not this block"]

    var body: some View {
        NavigationStack {
            Form {
                SceneSection(
                    SceneCard(
                        "handstand-hold", title: Text("Your program stays as it is"),
                        detail: Text("\(authorName) reads your reason next time."), size: .strip))
                Section(label: "Reason") {
                    ForEach(Self.reasons, id: \.self) { item in reasonRow(item) }
                }
                Section {
                    TextField("Add a note for \(authorName)", text: $note, axis: .vertical)
                        .lineLimit(1...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Reject draft")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Reject", role: .destructive) { onReject(reason) }
                        .tint(Palette.alert)
                }
            }
        }
        .presentationDetents([.large])
        .cue(.selection, trigger: chosen)
    }

    /// One reason, checked when chosen; tapping it again clears it.
    private func reasonRow(_ item: String) -> some View {
        let on = chosen == item
        return Button {
            chosen = on ? nil : item
        } label: {
            HStack {
                Text(verbatim: item).font(.topsetBody).foregroundStyle(Palette.ink)
                Spacer()
                if on {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(Palette.accentText)
                }
            }
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// The reason and the note together: "Too many sets. Keep the rows."
    private var reason: String? {
        let typed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = [chosen, typed.isEmpty ? nil : typed].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: ". ")
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) {
        RejectSheet(authorName: "Claude") { _ in }
    }
}
