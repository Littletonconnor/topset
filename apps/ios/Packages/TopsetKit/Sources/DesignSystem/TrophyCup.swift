import SwiftUI

/// A trophy for a challenge won: a steel cup on a dark plinth with the
/// challenge's own plate on its front. Steel, because gold is a new best's.
/// Without a plate it stands dark against the light, for a trophy still to win. It fills
/// the frame it is given and says nothing to VoiceOver: the words beside it do.
public struct TrophyCup: View {
    /// The plate on a cup's front: what it was won at.
    public struct Mark: Hashable, Sendable {
        let symbol: String
        let color: PlateColor

        /// - Parameter symbol: an SF Symbol.
        public init(_ symbol: String, color: PlateColor) {
            self.symbol = symbol
            self.color = color
        }

        /// The first trophy, before anyone knows which challenge it comes from.
        public static let open = Mark("flag.checkered", color: .teal)
    }

    private let mark: Mark?

    /// A cup is this much taller than it is wide.
    public nonisolated static let tall: CGFloat = 1.25

    /// - Parameter mark: nil for one nobody has won yet.
    public init(_ mark: Mark?) {
        self.mark = mark
    }

    public var body: some View {
        GeometryReader { proxy in
            let fit = CupPainter.fit(proxy.size)
            Canvas { context, size in
                var context = context
                context.concatenate(CupPainter.fit(size))
                let painter = CupPainter()
                if mark == nil { painter.shaded(in: context) } else { painter.paint(in: context) }
            }
            if mark != nil {
                // The light crosses it once, after it has been set down.
                Arriving { progress in
                    Canvas { context, size in
                        var context = context
                        context.concatenate(CupPainter.fit(size))
                        CupPainter().gleam(Turns.share(1, of: 2, at: progress), in: context)
                    }
                }
            }
            if let mark {
                TrophyPlate(mark.symbol, color: mark.color, size: CupPainter.plate.width * fit.a)
                    .position(CupPainter.plate.center.applying(fit))
            }
        }
        .aspectRatio(1 / Self.tall, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(alignment: .bottom) {
        TrophyCup(.init("figure.run", color: .green)).frame(height: 160)
        TrophyCup(.init("trophy", color: .red)).frame(height: 80)
        TrophyCup(nil).frame(height: 80)
    }
    .padding()
    .background(TrailLight.day.sky[2])
}
