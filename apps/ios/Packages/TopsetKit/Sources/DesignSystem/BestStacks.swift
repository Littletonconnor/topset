import SwiftUI

/// Someone's new bests, for a stack of gold plates.
public struct BestStack: Identifiable, Equatable, Sendable {
    public let id: String
    /// Under the count.
    let name: String
    let count: Int

    /// Nothing on the pin yet.
    var isEmpty: Bool { count == Self.none }
    private static let none = 0

    public init(id: String, name: String, count: Int) {
        self.id = id
        self.name = name
        self.count = count
    }

    /// The ground under the pins, for the numbers and names.
    public static let foot: CGFloat = 60

    /// Room for the tallest stack with its face, so a few new bests don't stand under an empty sky.
    public static func height(most: Int) -> CGFloat {
        let plates = BestStacksShape.plates(most, most: most)
        return max(foot + 68 + CGFloat(max(plates, 1)) * BestStacksShape.thickest, 200)
    }

    /// How wide this many stacks stand together, in the middle of the picture.
    public static func width(_ stacks: Int, in width: CGFloat) -> CGFloat {
        BestStacksShape(size: CGSize(width: width, height: 0), stacks: stacks, most: 0).column * CGFloat(stacks)
    }
}

/// Everyone's new bests as gold plates stacked on a pin, a plate each until there are too many to draw, the face of whoever
/// set them on top, the count and their name at the foot. It says nothing to VoiceOver: the page reads each stack.
public struct BestStacks<Face: View>: View {
    private let stacks: [BestStack]
    private let light: TrailLight
    private let face: (String, CGFloat) -> Face

    /// - Parameters:
    ///   - stacks: whoever has the most first.
    ///   - face: a person's round picture at the size it's given.
    public init(_ stacks: [BestStack], light: TrailLight, @ViewBuilder face: @escaping (String, CGFloat) -> Face) {
        self.stacks = stacks
        self.light = light
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = BestStacksShape(size: proxy.size, stacks: stacks.count, most: stacks.map(\.count).max() ?? 0)
            let landed = stacks.map { shape.plates($0.count) }
            Arriving { progress in
                let landing = StackLanding(before: [], done: landed, progress: progress)
                ZStack(alignment: .topLeading) {
                    Canvas { context, _ in
                        for index in stacks.indices { paint(index, shape, landing, in: context) }
                    }
                    ForEach(Array(stacks.enumerated()), id: \.element.id) { index, stack in
                        // Each face rides up on the plates as they land.
                        let resting = landing.resting(on: index + 1)
                        face(stack.id, shape.face).overlay { Circle().stroke(.white, lineWidth: 2) }
                            .position(x: shape.across(index), y: shape.faceHeight(over: resting))
                        foot(of: stack, isTight: shape.isTight)
                            .frame(width: shape.column)
                            .position(x: shape.across(index), y: shape.ground + BestStacksShape.foot / 2)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func foot(of stack: BestStack, isTight: Bool) -> some View {
        VStack(spacing: 0) {
            // A space keeps the names in line where there's no number.
            Text(verbatim: stack.isEmpty ? " " : "\(stack.count)")
                .font(isTight ? .topsetHeadline : .topsetTitle2)
                .monospacedDigit()
            Text(verbatim: stack.name)
                .font(isTight ? .topsetMicro : .topsetLabel)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 2)
        }
        .maxLines(1)
        .foregroundStyle(.white)
        .dynamicTypeSize(...DynamicTypeSize.large)
    }

    private func paint(_ index: Int, _ shape: BestStacksShape, _ landing: StackLanding, in context: GraphicsContext) {
        let count = landing.done[index]
        let top = shape.top(over: Double(count)) - 6
        let pin = CGRect(x: shape.across(index) - 2, y: top, width: 4, height: shape.ground - top)
        context.fill(
            Path(roundedRect: pin, cornerRadius: 2),
            with: .linearGradient(
                Gradient(colors: [light.steel.bright, light.steel.dark]), startPoint: pin.origin,
                endPoint: CGPoint(x: pin.maxX, y: pin.minY)))
        if count < 1 {
            // Where the first one goes.
            let place = Path(roundedRect: shape.plate(index, place: 0), cornerRadius: 4.5)
            context.fill(place, with: .color(.white.opacity(0.3)))
            context.stroke(place, with: .color(light.rim), lineWidth: 1.4)
        }
        for place in 0..<max(count, 0) {
            let over = landing.height(week: index + 1, place: place)
            guard over < 1 else { continue }
            let plate = shape.plate(index, place: place).offsetBy(dx: 0, dy: -over * (shape.ground - top))
            StackPainter.fill(
                Path(roundedRect: plate, cornerRadius: min(4.5, plate.height * 0.36)), in: plate,
                StackPainter.addedPlate, in: context)
        }
    }
}

extension Landscape.Stage {
    /// The plate behind the middle of the tallest stack.
    public static func stacks(most: Int) -> Self {
        let tall = BestStack.height(most: most) - BestStack.foot
        return .init(foot: BestStack.foot, up: BestStack.foot + tall / 2, radius: min(tall / 2, 96))
    }
}

/// Where the stacks go in their picture.
struct BestStacksShape: Equatable {
    let size: CGSize
    let stacks: Int
    /// The new bests on the tallest one.
    let most: Int

    /// Plates any higher than this are too thin to look like plates.
    private static let tallest = 10
    static let thickest: CGFloat = 17

    static let foot = BestStack.foot
    private static let margin: CGFloat = 16

    var column: CGFloat { min((size.width - Self.margin * 2) / CGFloat(max(stacks, 1)), 74) }
    /// Too many people for the large numbers.
    var isTight: Bool { column < 48 }
    var face: CGFloat { min(44, column * 0.84) }
    var ground: CGFloat { size.height - Self.foot }

    func across(_ index: Int) -> CGFloat {
        size.width / 2 + column * (CGFloat(index) - CGFloat(stacks - 1) / 2)
    }

    /// The tallest stack leaves room for the face on it.
    private var thickness: CGFloat {
        min(Self.thickest, max(ground - face - 14, 0) / CGFloat(max(plates(most), 1)))
    }

    /// The plates that stand for a count: one each, or a share of the tallest stack once that has too many.
    /// Whoever is behind stands lower, and anyone with a new best has a plate.
    func plates(_ count: Int) -> Int { Self.plates(count, most: most) }

    static func plates(_ count: Int, most: Int) -> Int {
        guard most > tallest, count > 0 else { return count }
        if count >= most { return tallest }
        return min(max(Int((Double(count * tallest) / Double(most)).rounded()), 1), tallest - 1)
    }

    /// Someone with none has room for their first.
    func top(over count: Double) -> CGFloat { ground - 2 - thickness * CGFloat(max(count, 1)) }

    func faceHeight(over count: Double) -> CGFloat { top(over: count) - 6 - face / 2 }

    func plate(_ index: Int, place: Int) -> CGRect {
        let width = min(54, column * 0.8)
        return CGRect(
            x: across(index) - width / 2, y: ground - 2 - thickness * CGFloat(place + 1), width: width,
            height: max(thickness - 1.6, 1))
    }
}

#Preview {
    BestStacks(
        [
            BestStack(id: "A", name: "Alex", count: 9), BestStack(id: "Y", name: "You", count: 7),
            BestStack(id: "J", name: "Jo", count: 0),
        ], light: .day
    ) { id, size in FriendFace(id: id, name: id, size: size, color: .purple)
    }
    .frame(height: 320)
    .background { Landscape(light: .day, stage: .stacks(most: 9)) }
}
