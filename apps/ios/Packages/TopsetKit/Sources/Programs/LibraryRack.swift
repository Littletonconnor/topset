import DesignSystem
import SwiftUI

/// A program's weeks as plates on a bar, in a row of All programs: one for
/// each week, blue as far up as its workouts were done, over a faint plate for
/// the whole week. It says nothing to VoiceOver: the words beside it do.
struct LibraryRack: View {
    /// The workouts done in each week, week 1 first.
    let done: [Int]
    /// The workouts a week asks for.
    let planned: Int

    nonisolated static let size = CGSize(width: 52, height: 30)

    var body: some View {
        Canvas { context, size in
            let bar = CGRect(x: 0, y: size.height / 2 - 1.5, width: size.width, height: 3)
            context.fill(Path(roundedRect: bar, cornerRadius: 1.5), with: .color(Palette.ink3))
            for week in done.indices {
                let whole = Self.plate(week, of: done.count, share: 1)
                // The row's own colour first, so the bar doesn't show through.
                context.fill(Path(roundedRect: whole, cornerRadius: Self.corner(whole)), with: .color(Palette.surface1))
                context.fill(Path(roundedRect: whole, cornerRadius: Self.corner(whole)), with: .color(Palette.surface3))
                guard let filled = Self.filled(week, done: done, planned: planned) else { continue }
                context.fill(Path(roundedRect: filled, cornerRadius: Self.corner(filled)), with: .color(Palette.accent))
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .accessibilityHidden(true)
    }

    /// The blue of one week, or nil with no workout done in it.
    nonisolated static func filled(_ week: Int, done: [Int], planned: Int) -> CGRect? {
        guard done[week] > 0, planned > 0 else { return nil }
        return plate(week, of: done.count, share: min(CGFloat(done[week]) / CGFloat(planned), 1))
    }

    /// One week's plate, standing across the bar's middle. Few weeks make plates no wider than a real one looks.
    nonisolated private static func plate(_ week: Int, of weeks: Int, share: CGFloat) -> CGRect {
        let step = min((size.width - 4) / CGFloat(max(weeks, 1)), 8)
        let start = (size.width - step * CGFloat(weeks)) / 2
        let height = size.height * share
        return CGRect(
            x: start + step * CGFloat(week) + step * 0.1, y: (size.height - height) / 2, width: step * 0.8,
            height: height)
    }

    nonisolated private static func corner(_ plate: CGRect) -> CGFloat { min(plate.width, plate.height) * 0.36 }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.s4) {
        LibraryRack(done: [4, 4, 3, 4, 4, 2, 4, 4], planned: 4)
        LibraryRack(done: [4, 4, 1, 0, 0, 0, 0, 0], planned: 4)
        LibraryRack(done: Array(repeating: 0, count: 12), planned: 3)
        LibraryRack(done: Array(repeating: 5, count: 16), planned: 5)
    }
    .padding()
    .background(Palette.surface1)
}
