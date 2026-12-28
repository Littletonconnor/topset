import SwiftUI

/// Everyone in a hang on one bar, side by side in front of the plate in the
/// sky, each under a pin with their own face. The bar bends as it takes them,
/// and a ring round a face closes on the time to beat. It says nothing to VoiceOver: the words beside it do.
public struct BarHang<Face: View>: View {
    private let hangers: [String]
    private let me: String?
    private let toBest: Double?
    private let light: TrailLight
    private let place: PicturePlace
    private let face: (String, CGFloat) -> Face
    /// Everyone's weight is on the bar.
    @State private var appeared = false
    @Environment(\.isSettled) private var isSettled

    /// - Parameters:
    ///   - hangers: who hangs, by id, from the left. The bar has room for `BarHangShape.most`.
    ///   - me: whose pin has the blue ring.
    ///   - toBest: how much of the best time the lifter has hung for, from 0 to 1; nil for no ring.
    ///   - face: a person's round picture at the size it's given.
    public init(
        hangers: [String], me: String?, toBest: Double? = nil, light: TrailLight, place: PicturePlace = .card,
        @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.hangers = Array(hangers.prefix(BarHangShape.most))
        self.me = me
        self.toBest = toBest
        self.light = light
        self.place = place
        self.face = face
    }

    /// 0 for a straight bar, 1 for one that has bent.
    private var loaded: Double { appeared || isSettled ? 1 : 0 }

    public var body: some View {
        GeometryReader { proxy in
            let shape = BarHangShape(room: PictureRoom(proxy.size, place: place), count: hangers.count)
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
                    BarFramePainter(shape: shape, light: light).posts(in: context)
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                ForEach(Array(hangers.enumerated()), id: \.element) { index, _ in
                    LitLifter(drawing: BarHangShape.drawing, light: light, layout: shape.lifter(index))
                        // The drawing has a short bar of its own, which the long one takes the place of.
                        .mask { shape.outline(index) }
                        .offset(y: shape.dip(at: shape.across(index)) * loaded)
                }
                LoadedHangBar(shape: shape, light: light, count: hangers.count, loaded: loaded)
                ForEach(Array(hangers.enumerated()), id: \.element) { index, id in
                    let tip = CGPoint(x: shape.across(index), y: shape.bar - 9 * shape.unit)
                    TrailPin(light: light, faceSize: shape.faceSize, mine: id == me) { face(id, shape.faceSize) }
                        .overlay(alignment: .top) {
                            if let toBest, id == me { BestRing(share: toBest, face: shape.faceSize) }
                        }
                        .position(TrailPin<Face>.middle(tip: tip, faceSize: shape.faceSize))
                        .offset(y: shape.dip(at: shape.across(index)) * loaded)
                }
            }
        }
        .clipped()
        .motion(.weight, value: loaded)
        .onAppear { appeared = true }
        .accessibilityHidden(true)
    }
}

/// Closes round a face as its time gets to the best one.
private struct BestRing: View {
    let share: Double
    let face: CGFloat

    /// Outside the pin's white edge.
    private static let room: CGFloat = 8

    var body: some View {
        let side = PinOutline.radius(face: face) * 2 + Self.room * 2
        ZStack {
            Circle().stroke(.white.opacity(0.35), lineWidth: 5)
            Circle().trim(from: 0, to: min(1, max(0, share)))
                .stroke(
                    share >= 1 ? Palette.recordShape : TrailLight.color(0x4AA8FF),
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .motion(.layout, value: share)
        }
        .frame(width: side, height: side)
        .offset(y: -Self.room)
    }
}

/// The bar and the hands on it, part of the way to where everyone's weight takes it.
private struct LoadedHangBar: View, Animatable {
    let shape: BarHangShape
    let light: TrailLight
    let count: Int
    var loaded: Double

    var animatableData: Double {
        get { loaded }
        set { loaded = newValue }
    }

    var body: some View {
        Canvas { context, _ in
            BarFramePainter(shape: shape, light: light).bar(over: count, loaded: loaded, in: context)
        }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        BarHang(hangers: ["a", "b"], me: "a", light: .day, place: .underWords(height: 140)) { _, size in
            Circle().fill(Palette.plateRed).frame(width: size, height: size)
        }
        .frame(width: 224, height: 212)
        BarHang(hangers: ["a", "b"], me: "a", light: .dusk, place: .screen(covered: 180, words: 100)) { _, size in
            Circle().fill(Palette.plateRed).frame(width: size, height: size)
        }
    }
}
