import SwiftUI

/// The plates a gym owns, face on and each its real size and colour. Tapping
/// one the gym doesn't have leaves its outline.
public struct PlatePicker: View {
    /// A plate on offer.
    public struct Plate: Equatable, Sendable {
        /// Its weight in pounds, which is what comes back.
        let loadLb: Double
        /// Its weight in the lifter's unit, as stamped.
        let stamped: Double
        /// What VoiceOver reads: "45 lb plates".
        let name: String

        public init(loadLb: Double, stamped: Double, name: String) {
            self.loadLb = loadLb
            self.stamped = stamped
            self.name = name
        }
    }

    private let plates: [Plate]
    private let selected: [Double]
    private let metric: Bool
    private let onChange: ([Double]) -> Void

    /// - Parameters:
    ///   - plates: every size on offer, heaviest first.
    ///   - selected: the ones the gym has, in pounds.
    public init(plates: [Plate], selected: [Double], metric: Bool, onChange: @escaping ([Double]) -> Void) {
        self.plates = plates
        self.selected = selected
        self.metric = metric
        self.onChange = onChange
    }

    /// The largest plate's width.
    static let widest: CGFloat = 46

    /// The sizes on offer that the gym has once `loadLb` is tapped.
    static func toggled(_ loadLb: Double, in plates: [Plate], selected: [Double]) -> [Double] {
        plates.map(\.loadLb).filter { ($0 == loadLb) != selected.contains($0) }
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(plates, id: \.loadLb) { plate in button(plate) }
        }
        .cue(.selection, trigger: selected)
    }

    private func button(_ plate: Plate) -> some View {
        let on = selected.contains(plate.loadLb)
        return Button {
            onChange(Self.toggled(plate.loadLb, in: plates, selected: selected))
        } label: {
            VStack(spacing: Space.s1) {
                PlateFace(plate: WeightPlate(plate.stamped, metric: metric), isOn: on)
                    .frame(maxWidth: Self.widest).frame(height: Self.widest)
                Text(plate.stamped, format: .number.precision(.fractionLength(0...2)))
                    .font(.topsetFootnote.weight(on ? .semibold : .regular))
                    .monospacedDigit()
                    .foregroundStyle(on ? Palette.ink : Palette.ink2)
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .inFixedShape()
            }
            .frame(maxWidth: .infinity, minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: plate.name))
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

/// A plate from the front: rim, face and the hole for the bar.
private struct PlateFace: View {
    let plate: WeightPlate
    let isOn: Bool

    var body: some View {
        Canvas { context, size in
            let radius = min(size.width, size.height) / 2 * WeightPlate.sizes[plate.size].radius / BarPlate.fullSize
            let middle = CGPoint(x: size.width / 2, y: size.height / 2)
            func circle(_ share: CGFloat) -> Path {
                let side = radius * share
                return Path(
                    ellipseIn: CGRect(x: middle.x - side, y: middle.y - side, width: side * 2, height: side * 2))
            }
            guard isOn else {
                context.stroke(
                    circle(0.94), with: .color(Palette.ink3), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                return
            }
            context.fill(circle(1), with: .color(plate.color.fill))
            context.stroke(circle(0.97), with: .color(.black.opacity(0.22)), lineWidth: 1)
            context.stroke(circle(0.76), with: .color(.black.opacity(0.18)), lineWidth: 1)
            context.fill(circle(0.34), with: .color(.white.opacity(0.75)))
            context.fill(circle(0.18), with: .color(.black.opacity(0.75)))
        }
    }
}

#Preview {
    @Previewable @State var on = [45.0, 25, 10]
    PlatePicker(
        plates: [45, 35, 25, 10, 5, 2.5].map { .init(loadLb: $0, stamped: $0, name: "\($0)") }, selected: on,
        metric: false
    ) { on = $0 }
    .padding()
    .background(Palette.surface1)
}
