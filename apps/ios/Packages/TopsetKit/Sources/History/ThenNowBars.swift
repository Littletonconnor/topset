import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Two sessions are a comparison, not a line: two bars from zero, so a small
/// gain looks small, each with the set it came from.
struct ThenNowBars: View {
    let first: ExerciseHistory.Step
    let last: ExerciseHistory.Step
    let history: ExerciseHistory

    var body: some View {
        let top = max(first.e1rmLb, last.e1rmLb)
        VStack(alignment: .leading, spacing: Space.s3) {
            bar(first, top: top, on: false, trailing: "First")
            bar(last, top: top, on: true, trailing: change)
            Text("Your line draws from the third session.")
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }

    private var change: String {
        let diff = (last.e1rmLb - first.e1rmLb).rounded()
        return diff == 0 ? "Same" : "\(diff > 0 ? "+" : "−")\(loadText(abs(diff)))"
    }

    private func bar(_ step: ExerciseHistory.Step, top: Double, on: Bool, trailing: String) -> some View {
        let set = history.sessions.first { $0.id == step.id }?.bestSetText
        let date = step.date.formatted(.dateTime.day().month(.abbreviated))
        let label = [date, set].compactMap { $0 }.joined(separator: " · ")
        return VStack(alignment: .leading, spacing: Space.s1) {
            HStack {
                Text(verbatim: label)
                Spacer(minLength: Space.s2)
                Text(verbatim: trailing)
            }
            .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: Radius.sm).fill(Palette.fillControl)
                    RoundedRectangle(cornerRadius: Radius.sm)
                        .fill(on ? Palette.accent : Palette.fillControlStrong)
                        .frame(width: proxy.size.width * step.e1rmLb / max(top, 1) * 0.92)
                    Text(verbatim: loadText(step.e1rmLb, whole: true))
                        .numberStyle(.sm)
                        .foregroundStyle(on ? Palette.onAccent : Palette.ink)
                        .padding(.leading, Space.s3)
                }
            }
            .frame(height: 40)
        }
        .accessibilityElement(children: .combine)
    }
}
