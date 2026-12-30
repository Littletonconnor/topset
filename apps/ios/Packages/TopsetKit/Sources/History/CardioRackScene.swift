import DesignSystem
import SwiftUI

/// The top of a cardio page with something on it: the number over a rack. All cardio has a shelf for each kind, which
/// opens its page; a kind has its month.
struct CardioRackScene: View {
    let title: String
    let page: CardioPage
    let place: SkyPlace
    let light: TrailLight
    let onOpen: (CardioGroup) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let month = page.month {
            SkyHeader(.dayRack(month.rack), place: place, light: light) {
                words(month.number, month.unit)
            } ground: {
                EmptyView()
            }
        } else if let rack = page.rack {
            SkyHeader(.rack(rack.shelves.map(\.drawn)), place: place, light: light, opens: opens(rack)) {
                words(rack.number, rack.unit)
            } ground: {
                RackCaption("\(rack.caption)").foregroundStyle(light.groundInk)
            }
        }
    }

    private func words(_ number: String, _ unit: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: title).font(.topsetTitle3)
                .fixedSize(horizontal: false, vertical: true)
            figure(number, unit)
        }
        .padding(.bottom, Space.s3)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func figure(_ number: String, _ unit: String) -> some View {
        let isLarge = typeSize.isAccessibilitySize
        // At the largest text what it counts goes under it, on as many lines as it needs.
        let line =
            isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.s1))
        return line {
            Text(verbatim: number).numberStyle(.hero).maxLines(1)
            Text(verbatim: unit).font(.topsetTitle2).maxLines(1)
        }
        .minimumScaleFactor(0.5)
    }

    private func opens(_ rack: CardioRack) -> KettlebellRack.Opens {
        .tap { id in
            if let kind = rack.shelves.first(where: { $0.id == id })?.kind { onOpen(kind) }
        }
    }
}

extension CardioRack.Shelf {
    fileprivate var drawn: KettlebellShelf {
        KettlebellShelf(id: id, name: name, bells: workouts, detail: detail, color: .blue, item: item)
    }
}
