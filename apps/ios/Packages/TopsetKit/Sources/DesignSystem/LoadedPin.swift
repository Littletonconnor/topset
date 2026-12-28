import SwiftUI

/// Plates lying flat on a pin, for every lift that isn't loaded on a straight
/// bar. A weight is the plates that make it, on a base with the number on its
/// front. A lift done with no weight is one plate for each set, with that
/// set's reps or time on its edge. When the weight changes or a set is done,
/// the old plates lift off and the new ones drop on. It says nothing to
/// VoiceOver: the words beside it do.
public struct LoadedPin: View {
    private let plates: [PinPlate]
    private let label: String?
    @State private var before: [PinPlate] = []
    /// How many changes there have been, and how many have played.
    @State private var changes = 0
    @State private var played = 0.0

    /// - Parameters:
    ///   - plates: what makes the weight, in any order.
    ///   - label: the weight, in the lifter's unit.
    ///   - gold: a gold band on the heaviest plate, for a new best.
    public init(plates: [WeightPlate], label: String, gold: Bool = false) {
        var pile = PinLayout.fitting(plates.sorted { $0.weight > $1.weight }.map(PinPlate.init))
        if gold, !pile.isEmpty { pile[0].gold = true }
        self.plates = pile
        self.label = label
    }

    /// - Parameters:
    ///   - sets: what each set done came to, "10" or "0:45", in order.
    ///   - gold: a gold band on the last one, for a new best.
    public init(sets: [String], gold: Bool = false) {
        var pile = PinPlate.sets(sets)
        if gold, !pile.isEmpty { pile[pile.count - 1].gold = true }
        plates = pile
        label = nil
    }

    static func hasPicture(_ name: String) -> Bool { UIImage(named: "gear-\(name)", in: .module, with: nil) != nil }

    public var body: some View {
        PinDrawing(plates: plates, before: before, label: label, progress: played - Double(changes) + 1)
            .onChange(of: plates) { old, new in
                // A gold band on the same plates is no change of weight.
                guard old.map(\.kind) != new.map(\.kind) else { return }
                before = old
                changes += 1
                Motion.animate(.weight) { played = Double(changes) }
            }
            .accessibilityHidden(true)
    }
}

/// One plate lying flat, in real millimetres.
struct PinPlate: Equatable {
    let picture: String
    let radius: CGFloat
    let thickness: CGFloat
    let color: PlateColor
    /// On its edge.
    var letters: String?
    var gold = false
    /// What makes it another plate; a gold band doesn't.
    var kind: String { "\(picture) \(letters ?? "")" }

    init(_ plate: WeightPlate) {
        let size = WeightPlate.sizes[plate.size]
        self.init(radius: size.radius, thickness: size.thickness, color: plate.color)
    }

    init(radius: CGFloat, thickness: CGFloat, color: PlateColor, letters: String? = nil) {
        picture = "pin-\(Int(radius))-\(Int(thickness))"
        self.radius = radius
        self.thickness = thickness
        self.color = color
        self.letters = letters
    }

    /// Thick enough to read, thinner once there are too many sets for that.
    static func sets(_ sets: [String]) -> [PinPlate] {
        let thickness: CGFloat = sets.count > PinLayout.thickSets ? 32 : 60
        return sets.suffix(PinLayout.thinSets).map {
            PinPlate(radius: 150, thickness: thickness, color: .blue, letters: $0)
        }
    }
}

/// Where everything on a pin goes, in points from millimetres.
struct PinLayout: Equatable {
    /// How many thick plates there is room for, and how many thin ones.
    static let thickSets = 6
    static let thinSets = 11
    /// The room for plates over the numbered base, in millimetres.
    static let room: CGFloat = 310
    /// How close a tall pile may be pressed together to fit.
    private static let tightest: CGFloat = 0.55

    let size: CGSize
    let hasLabel: Bool

    /// The base's height, and how far its foot is from the picture's bottom.
    var base: CGFloat { hasLabel ? 130 : 40 }
    var scale: CGFloat { size.height / (hasLabel ? 558 : 477) }
    var foot: CGPoint { CGPoint(x: size.width / 2, y: size.height - size.height * (hasLabel ? 0.128 : 0.115)) }

    /// The middle of something `millimetres` over the ground.
    func point(_ millimetres: CGFloat) -> CGPoint {
        CGPoint(x: foot.x, y: foot.y - millimetres * 0.985 * scale)
    }

    /// The middle of the plate in this place, 0 against the base. A tall pile
    /// is pressed together, so another plate still shows.
    func middle(of place: Int, _ plates: [PinPlate]) -> CGFloat {
        let tall = plates.reduce(0) { $0 + $1.thickness }
        let press = hasLabel && tall > Self.room ? Self.room / tall : 1
        return base + (plates.prefix(place).reduce(0) { $0 + $1.thickness } + plates[place].thickness / 2) * press
    }

    /// The heaviest that fit; the number on the base is the whole weight either way.
    static func fitting(_ plates: [PinPlate]) -> [PinPlate] {
        var left = room / tightest
        return Array(
            plates.prefix { plate in
                left -= plate.thickness
                return left >= 0
            })
    }
}

/// The pin part of the way from one weight to the next. What rests on it is
/// its own picture, drawn once for each plate that lands; only the plates on
/// their way are drawn on every frame.
private struct PinDrawing: View, Animatable {
    let plates: [PinPlate]
    let before: [PinPlate]
    let label: String?
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let change = LoadChange(from: before.map(\.kind), to: plates.map(\.kind), progress: progress)
        ZStack {
            RestingPin(plates: Array(plates.prefix(change.settled)), label: label).equatable()
            Canvas { context, size in
                LoadPainter(layout: PinLayout(size: size, hasLabel: label != nil))
                    .paintMoving(change, from: before, to: plates, in: context)
            }
        }
        // The pile gives a little under the last plate.
        .offset(y: change.give * Self.give)
    }

    /// The token's spring runs past its end by about half a percent.
    private static let give: CGFloat = 300
}

private struct RestingPin: View, Equatable {
    let plates: [PinPlate]
    let label: String?

    var body: some View {
        Canvas { context, size in
            LoadPainter(layout: PinLayout(size: size, hasLabel: label != nil))
                .paintResting(plates, label: label, in: context)
        }
    }
}

#Preview {
    @Previewable @State var heavy = false
    VStack(spacing: Space.s5) {
        LoadedPin(
            plates: (heavy ? [45, 45, 10] : [45, 25]).map { WeightPlate($0, metric: false) },
            label: heavy ? "100" : "70"
        )
        .frame(height: 148)
        LoadedPin(sets: heavy ? ["10", "9", "8"] : ["10", "9"]).frame(height: 148)
        LoadedPin(sets: []).frame(height: 148)
        Button("Load") { heavy.toggle() }
    }
    .background(TrailLight.dusk.plate.face)
}
