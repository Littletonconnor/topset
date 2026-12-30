import DesignSystem
import Store
import SwiftUI
import Training

/// A HIIT workout's move as a picture: its name, its weight and time, and its note, with the lifter doing it.
struct MoveCard: View {
    private let name: String
    private let detail: String?
    private let note: String?
    private let drawing: String
    private let size: Size
    @Environment(\.skyTime) private var skyTime

    enum Size {
        /// The best match, or a move in the workout.
        case wide(CGFloat)
        /// Two side by side.
        case half
    }

    init(_ name: String, detail: String? = nil, note: String? = nil, drawing: String, size: Size) {
        self.name = name
        self.detail = detail
        self.note = note
        self.drawing = drawing
        self.size = size
    }

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        PictureCard(height: height, foot: foot, aside: aside) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name).font(isWide ? .topsetTitle3 : .topsetHeadline)
                if let detail { DottedText(verbatim: detail).font(.topsetFootnote).monospacedDigit() }
                if let note { Text(verbatim: note).font(.topsetFootnote).maxLines(2) }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .onSky(light)
            .accessibilityElement(children: .combine)
        } picture: {
            LiftScene(drawing, light: light, across: isWide ? 0.8 : 0.68, tallest: isWide ? 104 : 74)
        }
    }

    private var isWide: Bool { if case .wide = size { true } else { false } }

    private var height: CGFloat {
        switch size {
        case .wide(let height): height
        case .half: 140
        }
    }

    /// A half card's words go over the lifter, a wide one's beside.
    private var foot: CGFloat { isWide ? Space.s4 : 80 }
    private var aside: CGFloat { isWide ? 140 : Space.s3 }
}

#Preview {
    VStack(spacing: Space.s3) {
        MoveCard(
            "Goblet Squat", detail: loadLabel(35), note: "Chest up, elbows in", drawing: "goblet-squat",
            size: .wide(112))
        HStack(spacing: Space.s3) {
            MoveCard("Burpee", drawing: "burpee", size: .half)
            MoveCard("Plank", detail: "0:40", drawing: "plank", size: .half)
        }
    }
    .padding()
    .background(Palette.bg)
}
