import SwiftUI
import Training

/// How hard the set was, on the Crown, while the rest already runs.
struct EffortScreen: View {
    /// Nil when skipped.
    let onAnswer: (Double?) -> Void
    @State private var rating: Double
    @FocusState private var crown: Bool

    init(target: Bounds?, onAnswer: @escaping (Double?) -> Void) {
        self.onAnswer = onAnswer
        _rating = State(initialValue: target.flatMap { RPE.whole($0.max) } ?? 8)
    }

    private var rpe: Double { min(10, max(6, rating.rounded())) }

    var body: some View {
        VStack(spacing: 4) {
            Text("How hard was it?").font(.headline)
            Spacer(minLength: 0)
            Text(EffortScale.current.value(rpe))
                .font(.system(size: 52, weight: .heavy))
                .monospacedDigit()
            Text(EffortScale.current.keyLabel(rpe))
                .font(.footnote)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            HStack {
                Button("Skip") { onAnswer(nil) }
                Button("Save") { onAnswer(rpe) }
                    .buttonStyle(.borderedProminent)
                    .handGestureShortcut(.primaryAction)
            }
        }
        .focusable()
        .focused($crown)
        .digitalCrownRotation(
            $rating, from: 6, through: 10, by: 1, sensitivity: .low, isContinuous: false,
            isHapticFeedbackEnabled: true
        )
        .onAppear { crown = true }
        .accessibilityElement(children: .contain)
        .accessibilityAdjustableAction { direction in
            rating = min(10, max(6, rpe + (direction == .increment ? 1 : -1)))
        }
    }
}
