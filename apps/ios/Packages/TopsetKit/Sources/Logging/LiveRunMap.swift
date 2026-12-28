import DesignSystem
import MapKit
import Store
import SwiftUI
import Training

/// The last picture over the figures, outdoors only: the route so far on an Apple map, close in at first and moving out as the route grows, so
/// the whole line shows. The map doesn't pan, so a sideways swipe always
/// changes page. The route stays on the phone (`RunRouteFiles`).
struct LiveRunMap: View {
    let track: RunTrack
    /// What the buttons cover at the top and the figures at the bottom: the route stays between them.
    let covered: EdgeInsets
    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var frame: RunMapFrame?

    var body: some View {
        map.safeAreaPadding(covered)
            .onChange(of: track.mapFrame(keeping: frame), initial: true) { _, next in
                guard let next, next != frame else { return }
                let opening = frame == nil
                frame = next
                if opening {
                    position = .region(next.region)
                } else {
                    Motion.animate(.scroll) { position = .region(next.region) }
                }
            }
    }

    private var map: some View {
        Map(position: $position, interactionModes: []) {
            RouteLines(track.mapLines.map { $0.map(\.coordinate) }, isFinished: false)
            UserAnnotation()
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
    }
}
