import DesignSystem
import SwiftUI

/// A change to this week offered on Today: why, the week as the picked choice
/// leaves it, every choice, and one button that does it.
struct WeekChoiceSheet: View {
    struct Option: Equatable, Identifiable {
        let id: String
        let title: String
        let detail: String
    }

    let title: String
    let reason: String
    /// The week as the picked choice leaves it; nil when no workout has a date to draw.
    let week: WeekStacks?
    /// The best first.
    let options: [Option]
    let selected: String?
    let button: String
    let onSelect: (String) -> Void
    let onDone: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    VStack(alignment: .leading, spacing: Space.s1) {
                        Text(verbatim: title).font(.topsetTitle1).foregroundStyle(Palette.ink)
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: reason).font(.topsetBody).foregroundStyle(Palette.ink2)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    week
                    choices
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s4)
            }
            .titleOnScroll(title)
            .background(Palette.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                PrimaryButton(button, detail: nil) {
                    dismiss()
                    onDone()
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
            .cue(.selection, trigger: selected)
        }
        .presentationDetents([.large])
    }

    private var choices: some View {
        VStack(spacing: 0) {
            ForEach(options) { option in
                let isBest = option.id == options.first?.id
                if !isBest { Divider().padding(.leading, Space.s4) }
                ChoiceRow(
                    option.title, detail: option.detail,
                    badge: isBest && options.count > 1 ? String(localized: "Best") : nil,
                    isSelected: option.id == selected
                ) {
                    Motion.animate(.layout) { onSelect(option.id) }
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s2)
            }
        }
        .cardSurface()
    }
}
