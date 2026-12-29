import DesignSystem
import SwiftUI

/// The top of a cardio page with something on it: the number over a rack that holds
/// one thing for each workout. A shelf of all cardio opens that kind's page.
struct CardioRackScene: View {
    let title: String
    let rack: CardioRack
    let place: SkyPlace
    let light: TrailLight
    let onOpen: (CardioGroup) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        SkyHeader(.rack(rack.shelves.map(\.drawn)), place: place, light: light, opens: opens) {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: title).font(.topsetTitle3)
                    .fixedSize(horizontal: false, vertical: true)
                number
            }
            .padding(.bottom, Space.s3)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        } ground: {
            RackCaption("\(rack.caption)").foregroundStyle(light.groundInk)
        }
    }

    private var number: some View {
        let isLarge = typeSize.isAccessibilitySize
        // At the largest text what it counts goes under it, on as many lines as it needs.
        let line =
            isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.s1))
        return line {
            Text(verbatim: rack.number).numberStyle(.hero).maxLines(1)
            Text(verbatim: rack.unit).font(.topsetTitle2).maxLines(1)
        }
        .minimumScaleFactor(0.5)
    }

    /// Only a kind has a page; a month's shelf is what it shows.
    private var opens: KettlebellRack.Opens? {
        guard rack.shelves.contains(where: { $0.kind != nil }) else { return nil }
        return .tap { id in
            if let kind = rack.shelves.first(where: { $0.id == id })?.kind { onOpen(kind) }
        }
    }
}

extension CardioRack.Shelf {
    fileprivate var drawn: KettlebellShelf {
        KettlebellShelf(id: id, name: name, bells: workouts, detail: detail, color: .blue, item: item)
    }
}
