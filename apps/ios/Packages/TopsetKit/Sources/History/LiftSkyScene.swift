import DesignSystem
import Store
import SwiftUI
import Training

/// The top of a lift's page: a loading pin for each workout or month, the lifter beside them in front of the plate,
/// and the words over and under them. Before the first workout the lifter has the picture alone.
struct LiftSkyScene: View {
    let exerciseID: String
    let title: String
    /// Nil while the workouts are being read.
    let picture: SkyPicture?
    /// There are no workouts to draw.
    let isEmpty: Bool
    /// "Your first time", in place of the weight while there are none.
    var emptyNote: String?
    let place: SkyPlace
    let light: TrailLight
    @Binding var selected: LiftPins.Pin.ID?

    var body: some View {
        SkyStage(place: place, light: light, height: LoadPins.height) {
            words
        } chart: {
            if let picture, !isEmpty, !picture.drawn.isEmpty {
                PinChart(picture: picture, light: light, width: place.width, selected: $selected)
            } else {
                Color.clear
            }
        } ground: {
            SkyGround(picture: isEmpty ? nil : picture, width: place.width, light: light, selected: selected)
        } sky: { chart in
            sky(over: chart)
        }
    }

    private func sky(over chart: CGRect) -> LiftSky {
        // Until the workouts are read the lifter waits where a year of pins leaves room.
        let pins = isEmpty ? 0 : picture?.drawn.count ?? LiftPins.most
        let room = LoadPins.room(beside: pins, width: place.width)
        let across = room.middle + place.margin
        return LiftSky(
            exerciseID, light: light, floor: chart.maxY,
            plate: CGPoint(x: across, y: chart.maxY - room.figure * 0.52), lifter: across, figure: room.figure,
            radius: 62 + room.figure * 0.2)
    }

    // MARK: The words

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: title).font(.topsetTitle3)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if isEmpty {
                if let emptyNote { Text(verbatim: emptyNote).font(.topsetLargeTitle) }
            } else {
                // Held open while the workouts are read, so nothing moves when they are.
                let words = picture?.words(touching: selected)
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: words?.number ?? " ").numberStyle(.hero)
                        .contentTransition(.numericText())
                    if let unit = words?.unit { Text(verbatim: unit).font(.topsetTitle2) }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                change(words)
                    .font(.topsetBody)
                    // One line, so touching a pin never moves the picture.
                    .maxLines(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// "↑ 10 lb since Jan 5", or a note.
    private func change(_ words: LiftSkyWords?) -> Text {
        switch words?.change {
        case .better(let size, let since):
            let arrow = Image(systemName: words?.goesDown == true ? "arrow.down" : "arrow.up")
            let gain = Text("\(arrow) \(size)").fontWeight(.semibold)
            return Text("\(gain) \(Text(verbatim: since))")
        case .note(let text): return Text(verbatim: text)
        case nil: return Text(verbatim: " ")
        }
    }
}
