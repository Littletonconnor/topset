import DesignSystem
import Store
import SwiftUI
import Training

/// How many minutes of cardio to aim for in a week. It opens a little over a
/// usual week, or on the target already set.
struct CardioTargetSheet: View {
    let usual: Int?

    @AppStorage(CardioTargetWeek.key) private var target = 0
    @State private var minutes = CardioTarget.suggested(usual: nil)
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                picker
                    .padding(.horizontal, Space.s4)
                    .padding(.top, Space.s2)
            }
            .background(Palette.bg)
            .navigationTitle("Weekly target")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
            }
            .safeAreaBar(edge: .bottom) {
                CardButton("Set target") {
                    target = minutes
                    Diagnostics.note("weekly cardio target set", area: "cardio")
                    dismiss()
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear { minutes = target > 0 ? target : CardioTarget.suggested(usual: usual) }
        .cue(.selection, trigger: minutes)
    }

    private var picker: some View {
        Card {
            VStack(spacing: Space.s4) {
                HStack {
                    step(-CardioTarget.step, "minus")
                    Spacer(minLength: Space.s2)
                    VStack(spacing: 0) {
                        Text(verbatim: minutes.formatted()).numberStyle(.xl).foregroundStyle(Palette.ink)
                        Text("minutes a week").font(.topsetBody).foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: Space.s2)
                    step(CardioTarget.step, "plus")
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Minutes a week")
                .accessibilityValue(Text(verbatim: minutes.formatted()))
                .accessibilityAdjustableAction { move($0 == .increment ? CardioTarget.step : -CardioTarget.step) }
                if let usual {
                    Text("Your usual week is \(usual) minutes.").font(.topsetBody).foregroundStyle(Palette.ink2)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func step(_ change: Int, _ symbol: String) -> some View {
        Button {
            move(change)
        } label: {
            Image(systemName: symbol)
                .font(.topsetTitle3)
                .foregroundStyle(Palette.accentText)
                .frame(width: 56, height: 56).inFixedShape()
                .background(Palette.fillControl, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .disabled(!CardioTarget.range.contains(minutes + change))
    }

    private func move(_ change: Int) {
        guard CardioTarget.range.contains(minutes + change) else { return }
        minutes += change
    }
}

#Preview {
    CardioTargetSheet(usual: 75)
}
