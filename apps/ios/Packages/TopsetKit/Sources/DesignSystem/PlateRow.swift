import SwiftUI

/// One of each plate a gym has, stood along the ground, the biggest first. It says nothing to VoiceOver: the list
/// under it does.
struct PlateRow: View {
    private let plates: [WeightPlate]
    private let light: TrailLight

    init(_ plates: [WeightPlate], light: TrailLight) {
        self.plates = plates.sorted { $0.weight > $1.weight }
        self.light = light
    }

    var body: some View {
        Canvas { context, size in
            let shape = PlateRowShape(width: size.width, plates: plates)
            let ink = light.ink
            for (plate, place) in zip(plates, shape.places) {
                let middle = CGPoint(x: place.x, y: size.height + 4 - place.radius)
                PlateFacePainter(
                    radius: place.radius, inks: .init(plate.color), hub: light.steel, letters: plate.letters,
                    ink: plate.color.ink
                )
                .paint(at: middle, in: context)
                if place.radius <= PlateFacePainter.lettered {
                    context.draw(
                        Text(verbatim: plate.letters).font(.system(size: 14, weight: .bold)).foregroundStyle(ink),
                        at: CGPoint(x: middle.x, y: middle.y - place.radius - 11))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 0) {
        PlateRow([45, 35, 25, 10, 5, 2.5].map { .init($0, metric: false) }, light: .day)
            .frame(height: PlateRowShape.height)
        GroundBar(light: .day).padding().background(TrailLight.day.ground)
    }
    .background(Color.cyan)
}
