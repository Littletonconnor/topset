import DesignSystem
import SwiftUI

/// What starts a row of Your progress: the lift it is about, or a symbol.
enum ProgressMark: Equatable {
    case lift(String)
    /// Grey unless it has a tint of its own.
    case symbol(String, tint: Color? = nil)
}

/// The small picture on the right of a row of Your progress.
enum ProgressPicture: Equatable {
    /// A line over time, oldest first.
    case line([Double], tint: Color)
    /// A count for each week, oldest first.
    case bars([Double])
    /// A muscle's sets, and the ones still to do.
    case sets(done: Int, target: Int)
    /// How far to a target, 0 to 1: green once it is reached.
    case meter(Double)
}

/// One row of Your progress: a mark, the news or the number, one line under it,
/// and at most one small picture. News, pinned numbers and an AI's findings
/// all draw this row, so the card reads as one list.
struct ProgressRow: View {
    let mark: ProgressMark
    let title: Text
    let detail: String
    let picture: ProgressPicture?

    /// The mark's column, so every row's words line up.
    static let markWidth: CGFloat = 40

    /// At the accessibility text sizes the words take the whole row.
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            if !typeSize.isAccessibilitySize { drawnMark.frame(width: Self.markWidth) }
            VStack(alignment: .leading, spacing: 2) {
                title.font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(2)
                Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).maxLines(2)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: Space.s2)
            if !typeSize.isAccessibilitySize { drawnPicture }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min + Space.s4)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var drawnMark: some View {
        switch mark {
        case .lift(let id): ExerciseIcon(id, size: Self.markWidth)
        case .symbol(let name, let tint):
            Image(systemName: name).font(.topsetSymbolRow).foregroundStyle(tint ?? Palette.ink2)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var drawnPicture: some View {
        switch picture {
        case .line(let points, let tint) where points.count > 1:
            StrengthLine(points: points, tint: tint).frame(width: 60, height: 30)
        case .bars(let values):
            FindingBars(values: values).frame(width: 60, height: 30)
        case .sets(let done, let target):
            SetSleeve(done: done, target: target).frame(width: 84, height: 20)
        case .meter(let share):
            ProgressMeter(share: share).frame(width: 60, height: 6)
        case .line, nil:
            EmptyView()
        }
    }
}

/// A bar that fills towards a target, green once it is there.
struct ProgressMeter: View {
    let share: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.track)
                Capsule().fill(share >= 1 ? Palette.statusUp : Palette.accent)
                    .frame(width: proxy.size.width * min(1, max(0, share)))
            }
        }
        .accessibilityHidden(true)
    }
}
