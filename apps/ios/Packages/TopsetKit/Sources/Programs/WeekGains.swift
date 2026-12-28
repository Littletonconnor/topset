import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The lifts that went up in a week, each with what it was and what it is
/// now: three, then the rest behind a row.
struct WeekGains: View {
    static let shown = 3

    private let gains: [WeeklyCheckIn.LiftResult]
    @State private var showsAll = false

    init(_ gains: [WeeklyCheckIn.LiftResult]) {
        self.gains = gains
    }

    var body: some View {
        let isCut = !showsAll && gains.count > Self.shown + 1
        VStack(spacing: 0) {
            ForEach(isCut ? Array(gains.prefix(Self.shown)) : gains) { gain in
                if gain.id != gains.first?.id { Divider().padding(.leading, LiftResultRow.inset) }
                LiftResultRow(gain, isUp: true)
            }
            if isCut {
                Divider().padding(.leading, LiftResultRow.inset)
                Button {
                    Motion.animate(.layout) { showsAll = true }
                } label: {
                    Text("\(gains.count - Self.shown) more").font(.topsetCallout.weight(.semibold))
                        .foregroundStyle(.tint)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .cardSurface()
    }
}

/// What the program came to: each main lift from its start to now, and how its goal ended.
struct ProgramResults: View {
    private let results: [WeeklyCheckIn.LiftResult]

    init(_ results: [WeeklyCheckIn.LiftResult]) {
        self.results = results
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(results) { result in
                if result.id != results.first?.id { Divider().padding(.leading, LiftResultRow.inset) }
                LiftResultRow(
                    result, isUp: result.goal.map { $0.status == .reached } ?? result.isUp,
                    outcome: result.goal.map(Self.outcome))
            }
        }
        .cardSurface()
    }

    /// "Hit", or "5 lb short".
    static func outcome(_ goal: BlockGoalProgress) -> String {
        goal.status == .reached
            ? String(localized: "Hit") : String(localized: "\(loadLabel(goal.toGoLb)) short")
    }
}

/// "Back Squat, was 250 × 5", and "255 × 5" in green once it has gone up.
struct LiftResultRow: View {
    private static let drawing: CGFloat = 40
    static let inset = Space.s4 + drawing + Space.s3

    private let result: WeeklyCheckIn.LiftResult
    private let isUp: Bool
    private let outcome: String?

    init(_ result: WeeklyCheckIn.LiftResult, isUp: Bool, outcome: String? = nil) {
        self.result = result
        self.isUp = isUp
        self.outcome = outcome
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(result.exerciseID, size: Self.drawing)
            SideBySide {
                AnswerText(title: result.name, detail: Self.was(result))
            } trailing: {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(verbatim: CoachText.set(result.now)).font(.topsetHeadline)
                        .foregroundStyle(isUp ? Palette.statusUp : Palette.ink)
                    if let outcome {
                        Text(verbatim: outcome).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .monospacedDigit()
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }

    /// "Was 250 × 5".
    static func was(_ result: WeeklyCheckIn.LiftResult) -> String {
        String(localized: "Was \(CoachText.set(result.start))")
    }
}
