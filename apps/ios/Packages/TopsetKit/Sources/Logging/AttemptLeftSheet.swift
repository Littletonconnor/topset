import DesignSystem
import Store
import SwiftUI
import Training

/// After an attempt made: how many more there were, which picks the next
/// weight, or stopping there.
struct AttemptLeftSheet: View {
    let set: WorkoutSet
    /// The weight each answer makes the next attempt.
    let next: [MaxDay.Left: Double]
    let onGo: (MaxDay.Left) -> Void
    let onStop: (MaxDay.Left) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var left = MaxDay.Left.one

    var body: some View {
        let made = loadText(set.loadLb ?? 0)
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(MaxDay.Left.allCases.reversed(), id: \.self) { choice in
                        if choice != .twoOrMore { Divider().padding(.leading, Space.s4) }
                        row(choice)
                    }
                }
                .cardSurface()
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s2)
            }
            .background(Palette.bg)
            .navigationTitle("Reps left at \(made)?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) {
                VStack(spacing: Space.s2) {
                    PrimaryButton(String(localized: "Go for \(loadText(next[left] ?? 0))"), detail: nil) {
                        onGo(left)
                        dismiss()
                    }
                    SecondaryButton("Stop at \(made)") {
                        onStop(left)
                        dismiss()
                    }
                }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
        .presentationDetents([.medium, .large])
        .cue(.selection, trigger: left)
    }

    static func title(_ left: MaxDay.Left) -> String {
        switch left {
        case .twoOrMore: String(localized: "2 or more")
        case .one: String(localized: "1")
        case .none: String(localized: "None")
        }
    }

    private func row(_ choice: MaxDay.Left) -> some View {
        Button {
            left = choice
        } label: {
            HStack(spacing: Space.s3) {
                Image(systemName: choice == left ? "largecircle.fill.circle" : "circle")
                    .font(.topsetTitle3)
                    .foregroundStyle(choice == left ? Palette.accentText : Palette.ink3)
                Text(verbatim: Self.title(choice)).font(.topsetBody).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Text("\(loadText(next[choice] ?? 0)) next").font(.topsetHeadline).monospacedDigit()
                    .foregroundStyle(Palette.ink)
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.gym)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(choice == left ? .isSelected : [])
    }
}
