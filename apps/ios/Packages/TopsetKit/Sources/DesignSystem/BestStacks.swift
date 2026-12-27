import SwiftUI

/// Someone's new bests, a gold plate each.
public struct BestStack: Identifiable, Equatable, Sendable {
    public let id: String
    let count: Int

    public init(id: String, count: Int) {
        self.id = id
        self.count = count
    }

    /// The ground under the pins, for the numbers.
    public static let foot: CGFloat = 60

    /// How wide this many stacks stand together, in the middle of the picture.
    public static func width(_ stacks: Int, in width: CGFloat) -> CGFloat {
        BestStacksShape(size: CGSize(width: width, height: 0), stacks: stacks, most: 0).column * CGFloat(stacks)
    }
}

/// Everyone's new bests as gold plates stacked on a pin, the face of whoever
/// set them on top and the count at the foot. It says nothing to VoiceOver: the page reads each stack.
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
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    for (index, stack) in stacks.enumerated() { paint(stack.count, at: index, shape, in: context) }
                }
                ForEach(Array(stacks.enumerated()), id: \.element.id) { index, stack in
                    face(stack.id, shape.face).overlay { Circle().stroke(.white, lineWidth: 2) }
                        .position(x: shape.across(index), y: shape.faceHeight(over: stack.count))
                    Text(verbatim: "\(stack.count)")
                        .font(shape.isTight ? .topsetHeadline : .topsetTitle2)
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .dynamicTypeSize(...DynamicTypeSize.large)
                        .position(x: shape.across(index), y: shape.ground + BestStacksShape.foot / 2)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func paint(_ count: Int, at index: Int, _ shape: BestStacksShape, in context: GraphicsContext) {
        let top = shape.top(over: count) - 6
        let pin = CGRect(x: shape.across(index) - 2, y: top, width: 4, height: shape.ground - top)
        context.fill(
            Path(roundedRect: pin, cornerRadius: 2),
            with: .linearGradient(
                Gradient(colors: [light.steel.bright, light.steel.dark]), startPoint: pin.origin,
                endPoint: CGPoint(x: pin.maxX, y: pin.minY)))
        for place in 0..<count {
            let plate = shape.plate(index, place: place)
            StackPainter.fill(
                Path(roundedRect: plate, cornerRadius: min(4.5, plate.height * 0.36)), in: plate,
                StackPainter.addedPlate, in: context)
        }
    }
}

/// Where the stacks go in their picture.
struct BestStacksShape: Equatable {
    let size: CGSize
    let stacks: Int
    /// The plates on the tallest one.
    let most: Int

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
    private var thickness: CGFloat { min(21, max(ground - face - 14, 0) / CGFloat(max(most, 1))) }

    func top(over count: Int) -> CGFloat { ground - 2 - thickness * CGFloat(count) }

    func faceHeight(over count: Int) -> CGFloat { top(over: count) - 6 - face / 2 }

    func plate(_ index: Int, place: Int) -> CGRect {
        let width = min(54, column * 0.8)
        return CGRect(
            x: across(index) - width / 2, y: ground - 2 - thickness * CGFloat(place + 1), width: width,
            height: max(thickness - 1.6, 1))
    }
}

#Preview {
    BestStacks([BestStack(id: "A", count: 9), BestStack(id: "Y", count: 7), BestStack(id: "J", count: 0)], light: .day)
    {
        id, size in FriendFace(id: id, name: id, size: size, color: .purple)
    }
    .frame(height: 320)
    .background { Landscape(light: .day, stage: .init(foot: BestStacksShape.foot)) }
}
