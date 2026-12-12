import DesignSystem
import SwiftUI

/// Home before there is a program, or after one ends: the two ways to get
/// one. Nothing on Home pretends to have data the lifter hasn't made yet.
struct FirstProgramCard: View {
    /// What the card is for, above the two rows.
    var intro: LocalizedStringKey =
        "Ask your AI to build one from your goal and week. It arrives here as a draft for you to check."
    /// "Ask Claude for a program", or "Connect your AI" before one is connected.
    let askTitle: String
    let onAsk: () -> Void
    let onWrite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(intro)
                .font(.topsetBody)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(Space.s4)
            row("sparkles", title: askTitle, detail: "It reads your log and sends a draft", action: onAsk)
            Divider().padding(.leading, Space.s4 + 30 + Space.s3)
            row("pencil", title: "Write it yourself", detail: "Days, exercises, sets and reps", action: onWrite)
        }
        .homeCard()
    }

    private func row(_ symbol: String, title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HomeRow(leading: { RowIcon(symbol) }, title: title, detail: detail, trailing: { Chevron() })
        }
        .buttonStyle(.plain)
    }
}
