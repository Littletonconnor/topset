import DesignSystem
import SwiftUI

/// A program's weeks as plates on a bar, in a row of All programs: one for
/// each week, blue as far up as its workouts were done, over a faint plate for
/// the whole week. A long program's weeks share a plate, so each stays wide
/// enough to see. It says nothing to VoiceOver: the words beside it do.
struct LibraryRack: View {
    /// The workouts done in each week, week 1 first.
    let done: [Int]
    /// The workouts a week asks for.
    let planned: Int

    nonisolated static let size = CGSize(width: 52, height: 30)
    /// More plates than this are a blur.
    nonisolated static let most = 12

    var body: some View {
        Canvas { context, size in
            let bar = CGRect(x: 0, y: size.height / 2 - 1.5, width: size.width, height: 3)
            context.fill(Path(roundedRect: bar, cornerRadius: 1.5), with: .color(Palette.ink3))
            let shares = Self.shares(done, planned: planned)
            for (index, share) in shares.enumerated() {
                let whole = Self.plate(index, of: shares.count, share: 1)
                // The row's own colour first, so the bar doesn't show through.
                context.fill(Path(roundedRect: whole, cornerRadius: Self.corner(whole)), with: .color(Palette.surface1))
                context.fill(Path(roundedRect: whole, cornerRadius: Self.corner(whole)), with: .color(Palette.surface3))
                guard share > 0 else { continue }
                let filled = Self.plate(index, of: shares.count, share: share)
                context.fill(Path(roundedRect: filled, cornerRadius: Self.corner(filled)), with: .color(Palette.accent))
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .accessibilityHidden(true)
    }

    /// How much of each plate is blue: a week's workouts done, or those of the weeks that share it.
    nonisolated static func shares(_ done: [Int], planned: Int) -> [CGFloat] {
        let together = max((done.count + most - 1) / most, 1)
        return stride(from: 0, to: done.count, by: together).map { first in
            let weeks = done[first..<min(first + together, done.count)]
            guard planned > 0 else { return 0 }
            return CGFloat(weeks.reduce(0) { $0 + min($1, planned) }) / CGFloat(planned * weeks.count)
        }
    }

    /// One plate, standing across the bar's middle. Few weeks make plates no wider than a real one looks.
    nonisolated static func plate(_ week: Int, of weeks: Int, share: CGFloat) -> CGRect {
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
        LibraryRack(done: Array(repeating: 5, count: 26), planned: 5)
    }
    .padding()
    .background(Palette.surface1)
}
