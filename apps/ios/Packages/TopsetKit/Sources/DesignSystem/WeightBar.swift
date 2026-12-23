import SwiftUI

/// The bar as the lifter loads it: the plates for one side, heaviest against
/// the collar, each the size and colour it has in the gym. When the weight
/// changes, plates that stay on stay put and the new ones slide down the
/// sleeve. It says nothing to VoiceOver: the words beside it do.
public struct WeightBar: View {
    private let plates: [WeightPlate]
    private let gold: Bool
    private let leading: CGFloat
    /// Plates that have ever been asked for, and how many of them have arrived.
    @State private var asked = 0
    @State private var arrived = 0.0

    /// - Parameters:
    ///   - plates: what goes on each side, in any order. None is just the bar.
    ///   - gold: a gold band on the heaviest plate, for a new best.
    ///   - leading: where the bar's near end starts.
    public init(plates: [WeightPlate], gold: Bool = false, leading: CGFloat = 0) {
        self.plates = WeightPlate.fitting(plates)
        self.gold = gold
        self.leading = leading
    }

    public var body: some View {
        WeightBarDrawing(
            plates: plates.enumerated().map { $1.onBar(gold: gold && $0 == 0) }, leading: leading, asked: asked,
            arrived: arrived
        )
        .onChange(of: plates) { old, new in
            asked += Self.added(from: old, to: new)
            Motion.animate(.layout) { arrived = Double(asked) }
        }
        .accessibilityHidden(true)
    }

    /// How many plates go on after the ones both loads share.
    static func added(from old: [WeightPlate], to new: [WeightPlate]) -> Int {
        new.count - zip(old, new).prefix { $0 == $1 }.count
    }
}

/// The bar with the last plates part of the way on.
private struct WeightBarDrawing: View, Animatable {
    let plates: [BarPlate]
    let leading: CGFloat
    let asked: Int
    var arrived: Double

    var animatableData: Double {
        get { arrived }
        set { arrived = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let onTheWay = max(0, Double(asked) - arrived)
            BarPainter(
                layout: BarLayout(size: size, leading: leading, slots: 1), plates: plates,
                loaded: max(0, Double(plates.count) - onTheWay)
            )
            .paint(in: context)
        }
    }
}

#Preview {
    @Previewable @State var heavy = false
    VStack(spacing: Space.s5) {
        WeightBar(plates: [], leading: 40).frame(height: 160)
        WeightBar(
            plates: (heavy ? [45, 45, 5] : [45, 2.5]).map { WeightPlate($0, metric: false) }, leading: 40
        )
        .frame(height: 160)
        WeightBar(plates: [25, 20, 10, 2.5].map { WeightPlate($0, metric: true) }, gold: true, leading: 40)
            .frame(height: 160)
        Button("Load") { heavy.toggle() }
    }
    .background(Palette.surface1)
}
