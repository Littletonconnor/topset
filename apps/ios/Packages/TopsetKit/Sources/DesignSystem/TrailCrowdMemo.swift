import CoreGraphics

/// The last crowd worked out, so a trail redrawn with the same people on the
/// same path reads it instead of placing everyone again. `Path` is the shape
/// of the trail, which holds the picture's size.
final class TrailCrowdMemo<Path: Equatable> {
    private var last: (walkers: [TrailWalker], path: Path, crowd: TrailCrowd)?

    func crowd(_ walkers: [TrailWalker], on path: Path, make: () -> TrailCrowd) -> TrailCrowd {
        if let last, last.walkers == walkers, last.path == path { return last.crowd }
        let crowd = make()
        last = (walkers, path, crowd)
        return crowd
    }
}
