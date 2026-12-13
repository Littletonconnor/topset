import DesignSystem
import SwiftUI

/// The sheet a long press opens: a short list of actions, with the
/// destructive one last and confirmed in the same sheet, never by a custom
/// delete button on the row.
struct OptionsSheet: View {
    struct Option: Identifiable {
        let title: LocalizedStringKey
        let systemImage: String
        let action: () -> Void
        var id: String { systemImage }
    }

    let title: String
    let options: [Option]
    /// "Delete set", and what the confirmation asks: "Delete set 2?".
    let destructive: (title: LocalizedStringKey, question: LocalizedStringKey, action: () -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false

    var body: some View {
        NavigationStack {
            List {
                if confirming, let destructive {
                    confirmation(destructive)
                } else {
                    Section {
                        ForEach(options) { option in
                            Button {
                                dismiss()
                                option.action()
                            } label: {
                                Label(option.title, glyph: option.systemImage)
                            }
                            .foregroundStyle(Palette.ink)
                        }
                    }
                    if let destructive {
                        Section {
                            Button(role: .destructive) {
                                Motion.animate(.layout) { confirming = true }
                            } label: {
                                Label(destructive.title, glyph: "trash")
                            }
                        }
                    }
                }
            }
            .navigationTitle(Text(verbatim: title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", glyph: "xmark") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
        .sensoryFeedback(.warning, trigger: confirming) { _, new in new }
    }

    private func confirmation(
        _ destructive: (title: LocalizedStringKey, question: LocalizedStringKey, action: () -> Void)
    ) -> some View {
        Section {
            Button(role: .destructive) {
                dismiss()
                destructive.action()
            } label: {
                Label(destructive.title, glyph: "trash")
            }
            Button("Cancel") {
                Motion.animate(.layout) { confirming = false }
            }
            .foregroundStyle(Palette.ink)
        } header: {
            SectionLabel(destructive.question)
        }
    }
}
