import SwiftUI

/// A picture that plays once as it comes on screen: plates landing, a hand turning to its number.
/// It rests on its last moment, which is all Reduce Motion and a still picture ever show.
public struct Arriving<Picture: View>: View {
    private let picture: (Double) -> Picture

    @State private var arrived = false
    @Environment(\.isSettled) private var isSettled

    /// - Parameter picture: the picture this far in, from 0 to 1, and a little past it while the spring settles.
    public init(@ViewBuilder _ picture: @escaping (Double) -> Picture) {
        self.picture = picture
    }

    public var body: some View {
        PartWay(progress: arrived || isSettled ? 1 : 0, picture: picture)
            .motion(.weight, value: arrived)
            .onAppear { arrived = true }
    }
}

private struct PartWay<Picture: View>: View, Animatable {
    var progress: Double
    let picture: (Double) -> Picture

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View { picture(progress) }
}

/// Several things moving one after another within one change, each starting before the last has finished.
public nonisolated enum Turns {
    /// The share of the whole change one of them takes.
    static let each = 0.45

    /// How far one of them is, from 0 to 1.
    ///
    /// - Parameter place: 0 for the first to go.
    public static func share(_ place: Int, of count: Int, at progress: Double) -> Double {
        guard progress < 1 else { return 1 }
        let start = Double(place) / Double(max(count - 1, 1)) * (1 - each)
        return min(1, max(0, (progress - start) / each))
    }
}
