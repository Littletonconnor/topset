import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// How one goal is going: the lift and its status, the set it could do now
/// against the goal set, and a bar from where the program started (empty) to
/// the goal (full).
struct GoalProgressRow: View {
    let line: WeeklyCheckIn.GoalLine

    static let drawing: CGFloat = 40

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(line.exerciseID, size: Self.drawing)
            VStack(alignment: .leading, spacing: Space.s1) {
                SideBySide(alignment: .firstTextBaseline) {
                    Text(verbatim: line.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                } trailing: {
                    if let status = line.progress?.status {
                        Text(verbatim: CheckInText.status(status)).font(.topsetFootnote.weight(.semibold))
                            .foregroundStyle(Self.colour(status))
                    }
                }
                if let progress = line.progress {
                    SideBySide(alignment: .firstTextBaseline) {
                        Text("\(CheckInText.set(progress.now)) now")
                    } trailing: {
                        Text("Goal \(CheckInText.set(line.goal))")
                    }
                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    GoalBar(share: progress.share, reached: progress.status == .reached)
                } else {
                    Text("Goal \(CheckInText.set(line.goal)) · log a set to start")
                        .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }

    /// Green when reached or ahead, orange when behind or stuck, quiet otherwise.
    static func colour(_ status: GoalStatus) -> Color {
        switch status {
        case .reached, .ahead: Palette.statusUp
        case .behind, .flat: Palette.attention
        case .onPace: Palette.ink2
        }
    }
}

/// From the program's start (empty) to the goal (full).
struct GoalBar: View {
    let share: Double
    let reached: Bool

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.track)
                Capsule().fill(reached ? Palette.statusUp : Palette.accent)
                    .frame(width: max(8, proxy.size.width * min(1, max(0, share))))
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}
