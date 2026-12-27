import DesignSystem
import SwiftUI

/// How many push-ups were just done, on one big number. It opens on the last
/// count, since most people do the same set again.
struct AddPushUpsSheet: View {
    let onAdd: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @AppStorage("push-ups-added") private var last = 20
    @State private var amount = 20

    /// As many as the server takes at once.
    private static let most = 500

    var body: some View {
        NavigationStack {
            VStack(spacing: Space.s4) {
                HStack {
                    step(-1, "minus", label: "One fewer").disabled(amount <= 1)
                    Spacer(minLength: Space.s2)
                    Text(verbatim: "\(amount)")
                        .numberStyle(.xl)
                        .foregroundStyle(Palette.ink)
                        .contentTransition(.numericText(value: Double(amount)))
                        .maxLines(1)
                    Spacer(minLength: Space.s2)
                    step(1, "plus", label: "One more").disabled(amount >= Self.most)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Push-ups"))
                .accessibilityValue(Text(verbatim: "\(amount)"))
                .accessibilityAdjustableAction { direction in
                    amount = min(max(amount + (direction == .increment ? 1 : -1), 1), Self.most)
                }
                PrimaryButton(String(localized: "Add \(amount)"), detail: nil) {
                    last = amount
                    onAdd(amount)
                    dismiss()
                }
            }
            .padding(.horizontal, Space.s4)
            .frame(maxHeight: .infinity)
            .background(Palette.bg)
            .navigationTitle("Add push-ups")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
            }
        }
        .presentationDetents([.height(300), .large])
        .onAppear { amount = min(max(last, 1), Self.most) }
        .cue(.selection, trigger: amount)
    }

    /// Held down, it keeps counting.
    private func step(_ by: Int, _ symbol: String, label: LocalizedStringKey) -> some View {
        Button {
            Motion.animate(.tap) { amount = min(max(amount + by, 1), Self.most) }
        } label: {
            Image(systemName: symbol)
                .font(.topsetTitle2)
                .inFixedShape()
                .foregroundStyle(Palette.accentText)
                .frame(width: 60, height: 60)
                .background(Palette.fillControl, in: .circle)
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(label)
    }
}
