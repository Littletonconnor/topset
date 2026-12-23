import SwiftUI
import UIKit

/// The bar friends load together: a real barbell seen from its end, with a
/// plate for each workout done. The newest plate faces you with its owner's
/// name, a gold band marks a new best, bare steel is what is left, and the
/// clip goes on once every workout is done. A plate that arrives while the
/// bar is on screen slides down the sleeve.
///
/// It draws rendered pictures of each part rather than a 3D scene, so it
/// costs one still image and scrolls like one. It says nothing to VoiceOver:
/// the words beside it do.
public struct LoadedBar: View {
    public struct Plate: Equatable, Sendable {
        let color: PlateColor
        /// Lettered round the plate in capitals, as a plate's maker is.
        let letters: String
        /// Set a new best in that workout.
        let gold: Bool

        public init(color: PlateColor, name: String, gold: Bool = false) {
            self.color = color
            letters = String(name.uppercased().prefix(10))
            self.gold = gold
        }
    }

    private let plates: [Plate]
    private let planned: Int
    private let leading: CGFloat
    /// Plates on the bar, with a part of one while it slides on.
    @State private var loaded: Double

    /// - Parameters:
    ///   - plates: oldest first, one for each workout done.
    ///   - planned: how many workouts fill the bar.
    ///   - leading: where the bar's near end starts, leaving room for words before it.
    public init(plates: [Plate], planned: Int, leading: CGFloat = 0) {
        let planned = max(planned, plates.count)
        let drawn = BarLayout.drawn(done: plates.count, planned: planned)
        self.plates = plates.suffix(drawn)
        self.planned = planned
        self.leading = leading
        _loaded = State(initialValue: Double(drawn))
    }

    /// Whether the bundle holds the picture of a part, which its test asks.
    static func hasPicture(_ name: String) -> Bool { UIImage(named: "barbell-\(name)", in: .module, with: nil) != nil }

    public var body: some View {
        BarDrawing(
            plates: plates, slots: min(max(planned, 1), BarLayout.mostPlates), leading: leading, loaded: loaded
        )
        .onChange(of: plates.count) { old, new in
            if new > old {
                Motion.animate(.layout) { loaded = Double(new) }
            } else {
                loaded = Double(new)
            }
        }
        .cue(trigger: plates.count) { old, new in new > old ? .setLogged : nil }
        .accessibilityHidden(true)
    }
}

/// The bar with `loaded` plates on, so the last one can be part of the way.
private struct BarDrawing: View, Animatable {
    let plates: [LoadedBar.Plate]
    let slots: Int
    let leading: CGFloat
    var loaded: Double

    var animatableData: Double {
        get { loaded }
        set { loaded = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let layout = BarLayout(size: size, leading: leading, slots: slots)
            let thickness = layout.thickness
            let drawn = plates.map { plate in
                BarPlate(
                    picture: "plate-\(thickness)", radius: BarPlate.fullSize, thickness: CGFloat(thickness),
                    color: plate.color, letters: plate.letters, gold: plate.gold)
            }
            BarPainter(layout: layout, plates: drawn, loaded: loaded, clipped: plates.count == slots)
                .paint(in: context)
        }
    }
}

#Preview {
    VStack(spacing: Space.s5) {
        LoadedBar(plates: [], planned: 14, leading: 40).frame(height: 160)
        LoadedBar(
            plates: [
                .init(color: .blue, name: "Sam"), .init(color: .red, name: "Riley", gold: true),
                .init(color: .yellow, name: "Maya"), .init(color: .green, name: "Jo"),
            ], planned: 9, leading: 40
        ).frame(height: 160)
        LoadedBar(
            plates: [.init(color: .blue, name: "Sam"), .init(color: .red, name: "Riley")], planned: 2, leading: 40
        )
        .frame(height: 160)
    }
    .background(Palette.surface1)
}
