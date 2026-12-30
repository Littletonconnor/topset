import DesignSystem
import Store
import SwiftUI

/// The top of History: how many lifts are up, over a plate for each, stamped with what went on it. A plate opens its
/// lift.
struct HistoryHeader: View {
    /// Nil until the lifts are read: the sky holds their place.
    let sky: HistorySky?
    /// Who stands there with cardio alone: whoever did the last.
    let lifterID: String?
    /// Whether the rack may need two shelves, so the page under it doesn't move when the lifts are read.
    let isTall: Bool
    let place: SkyPlace
    let light: TrailLight
    let onOpen: (String) -> Void

    var body: some View {
        SkyHeader(picture, place: place, light: light, startsBesideBar: true, opens: .tap(onOpen)) {
            let title = String(localized: "History")
            // Level with the bar's buttons, so the big line starts under them and has the width to itself.
            if sky?.title != title {
                Text(verbatim: title).font(.topsetHeadline).frame(minHeight: HitTarget.min)
                    .accessibilityAddTraits(.isHeader)
            }
            SkyWords(title: sky?.title ?? " ", detail: sky.map(\.detail) ?? " ")
        } ground: {
            EmptyView()
        }
    }

    private var picture: HeaderPicture {
        if let rack = sky?.rack { return .gains(rack) }
        if let lifterID { return .lifter(lifterID) }
        return .gains(GainRack([], isTall: isTall))
    }
}
