import DesignSystem
import Store
import SwiftUI

/// The top of History: how many lifts are up, over a pin for each lift done lately. A pin opens its lift.
struct HistoryHeader: View {
    /// Nil until the lifts are read: the sky holds their place.
    let sky: HistorySky?
    /// Who stands there with no weight to stack: whoever did the last lift, or the last cardio.
    let lifterID: String?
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
            // The names keep their place from the first frame, so the page under them doesn't move when they come.
            if sky?.pins.isEmpty != true {
                PlatePins.LiftNames(sky?.pins ?? [], light: light, note: sky?.note ?? " ", onSelect: onOpen)
            }
        }
    }

    private var picture: HeaderPicture {
        if let lifterID, sky?.pins.isEmpty != false { return .lifter(lifterID) }
        return .plates(sky?.pins ?? [], room: PlatePins.tall)
    }
}
