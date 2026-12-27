import SwiftUI

/// Another app's list of workouts with its Export button, the file it makes in
/// the air, and Topset with the workouts in it as blue days. Drawn once in one
/// canvas, on a picture 290 points wide, from the foot of its frame up.
struct ExportHandOff: View {
    private static let picture = CGSize(width: 290, height: 252)
    private static let phone = CGSize(width: 84, height: 128)

    var body: some View {
        Canvas { context, size in
            var context = context
            context.translateBy(x: (size.width - Self.picture.width) / 2, y: size.height - Self.picture.height)
            flight(in: context)
            phone(at: CGPoint(x: 16, y: 104), turned: -6, in: context) { otherApp(in: $0) }
            phone(at: CGPoint(x: 190, y: 104), turned: 6, in: context) { topset(in: $0) }
            file(in: context)
        }
    }

    // MARK: The phones

    private func phone(
        at corner: CGPoint, turned: Double, in context: GraphicsContext, screen: (GraphicsContext) -> Void
    ) {
        var context = context
        let phone = Self.phone
        context.translateBy(x: corner.x + phone.width / 2, y: corner.y + phone.height / 2)
        context.rotate(by: .degrees(turned))
        context.translateBy(x: -phone.width / 2, y: -phone.height / 2)
        context.fill(
            Path(ellipseIn: CGRect(x: 0, y: phone.height - 2, width: phone.width, height: 8)),
            with: .color(TrailLight.day.shadow.opacity(0.3)))
        context.fill(
            box(CGRect(x: 0, y: 0, width: phone.width, height: phone.height), round: 15), with: .color(Self.body))
        context.fill(
            box(CGRect(x: 4, y: 4, width: phone.width - 8, height: phone.height - 8), round: 11.5), with: .color(.white)
        )
        context.fill(box(CGRect(x: 30, y: 8, width: 24, height: 6), round: 3), with: .color(Self.body))
        screen(context)
    }

    private func otherApp(in context: GraphicsContext) {
        for (top, width) in [(22, 34), (46, 42), (70, 28)] as [(CGFloat, CGFloat)] {
            context.fill(box(CGRect(x: 11, y: top, width: 62, height: 20), round: 6), with: .color(Self.row))
            context.fill(box(CGRect(x: 17, y: top + 5, width: width, height: 4), round: 2), with: .color(Self.words))
            context.fill(
                box(CGRect(x: 17, y: top + 12, width: width * 0.6, height: 3.4), round: 1.7),
                with: .color(Self.words.opacity(0.5)))
        }
        context.fill(box(CGRect(x: 11, y: 97, width: 62, height: 19), round: 9.5), with: .color(Self.button))
        context.draw(
            Text("Export").font(.system(size: 11, weight: .bold)).foregroundStyle(.white),
            at: CGPoint(x: 42, y: 106.5))
    }

    /// Topset's mark, and its calendar with every workout already in it.
    private func topset(in context: GraphicsContext) {
        context.fill(box(CGRect(x: 29, y: 20, width: 26, height: 26), round: 6.5), with: .color(.black))
        for (line, width) in [7, 11.5, 15.5].enumerated() {
            context.fill(
                box(CGRect(x: 42 - width / 2, y: 26 + CGFloat(line) * 5.2, width: width, height: 3.6), round: 1.8),
                with: .color(line == 0 ? Palette.plateBlue : .white))
        }
        for week in 0..<5 {
            for day in 0..<6 {
                let isTrained = Self.trained.contains(week * 6 + day)
                context.fill(
                    dot(CGPoint(x: 14 + CGFloat(day) * 11.2, y: 62 + CGFloat(week) * 11.2), 4.1),
                    with: .color(isTrained ? Palette.plateBlue : Self.row))
            }
        }
    }

    // MARK: The file

    /// Dots from one phone to the other, clear of the file, and the point they end in.
    private func flight(in context: GraphicsContext) {
        for step in [0, 1, 2, 3, 9, 10, 11] {
            context.fill(dot(Self.flown(CGFloat(step) / 12), 2.4), with: .color(.white))
        }
        let end = Self.flown(1)
        let point = Path { path in
            path.move(to: CGPoint(x: end.x - 10, y: end.y - 7))
            path.addLine(to: CGPoint(x: end.x + 1, y: end.y + 3))
            path.addLine(to: CGPoint(x: end.x + 2, y: end.y - 12))
        }
        context.stroke(
            point, with: .color(.white), style: StrokeStyle(lineWidth: 3.6, lineCap: .round, lineJoin: .round))
    }

    private func file(in context: GraphicsContext) {
        var context = context
        let middle = Self.flown(0.5)
        context.translateBy(x: middle.x, y: middle.y)
        context.rotate(by: .degrees(5))
        context.translateBy(x: -17, y: -22.5)
        let corner: CGFloat = 11
        let sheet = Path { path in
            path.addLines([
                CGPoint(x: 0, y: 0), CGPoint(x: 34 - corner, y: 0), CGPoint(x: 34, y: corner),
                CGPoint(x: 34, y: 45), CGPoint(x: 0, y: 45),
            ])
            path.closeSubpath()
        }
        var raised = context
        raised.addFilter(.shadow(color: TrailLight.day.shadow.opacity(0.3), radius: 2, y: 2))
        raised.fill(sheet, with: .color(.white))
        // Rounds the sheet's corners off.
        context.stroke(sheet, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        let fold = Path { path in
            path.addLines([
                CGPoint(x: 34 - corner, y: 0), CGPoint(x: 34, y: corner), CGPoint(x: 34 - corner, y: corner),
            ])
            path.closeSubpath()
        }
        context.fill(fold, with: .color(Palette.plateBlue.opacity(0.3)))
        // A dumbbell: these are workouts.
        for part in [
            box(CGRect(x: 5, y: 25.5, width: 24, height: 3), round: 1.5),
            box(CGRect(x: 8, y: 19, width: 5, height: 16), round: 1.8),
            box(CGRect(x: 21, y: 19, width: 5, height: 16), round: 1.8),
        ] {
            context.fill(part, with: .color(Palette.plateBlue))
        }
    }

    /// Along the arc from the Export button's phone to Topset's, from 0 to 1.
    private static func flown(_ share: CGFloat) -> CGPoint {
        let back = 1 - share
        return CGPoint(
            x: back * back * 98 + 2 * back * share * 146 + share * share * 196,
            y: back * back * 150 + 2 * back * share * 88 + share * share * 146)
    }

    // MARK: Shapes and inks

    private func box(_ frame: CGRect, round: CGFloat) -> Path { Path(roundedRect: frame, cornerRadius: round) }

    private func dot(_ middle: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2))
    }

    /// The days trained, across five weeks of six.
    private static let trained: Set = [0, 2, 4, 7, 9, 11, 12, 14, 17, 19, 21, 22, 24, 26, 28]
    private static let body = TrailLight.color(0x10262F)
    private static let row = TrailLight.color(0xE3EAF0)
    private static let words = TrailLight.color(0x7D8A93)
    private static let button = TrailLight.color(0x5C6B75)
}

#Preview {
    ExportHandOff().frame(width: 290, height: 252).background(TrailLight.day.sky[0])
}
