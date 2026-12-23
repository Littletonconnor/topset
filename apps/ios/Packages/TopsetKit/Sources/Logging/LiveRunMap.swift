import DesignSystem
import MapKit
import SwiftUI
import Training

/// Behind the third page, outdoors only: the route so far on an Apple map,
/// following you, over the whole screen. The map doesn't pan, so a sideways
/// swipe always changes page. The route stays on the phone.
struct LiveRunMap: View {
    let track: RunTrack
    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)

    var body: some View {
        Map(position: $position, interactionModes: []) {
            UserAnnotation()
            ForEach(Array(track.route.enumerated()), id: \.offset) { _, line in
                MapPolyline(
                    coordinates: line.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
                )
                .stroke(Palette.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            }
            if let start = track.route.first?.first {
                Annotation(
                    "Start", coordinate: CLLocationCoordinate2D(latitude: start.latitude, longitude: start.longitude)
                ) {
                    Circle().fill(Palette.statusUp).frame(width: 14, height: 14)
                        .overlay(Circle().stroke(Palette.onAccent, lineWidth: 3))
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
    }
}

/// The third page: distance, mile time and time in a glass bar over the map.
struct LiveRunMapBar: View {
    let reading: LiveRunReading

    var body: some View {
        let mile = reading.unit == .mi
        return HStack {
            figure("\(reading.distanceText) \(reading.unitText)", label: Text("Distance"))
            Spacer()
            figure(
                (reading.recentPace ?? reading.avgPace).map(timeText) ?? "",
                label: Text(mile ? "Mile time now" : "Km time now"))
            Spacer()
            figure(timeText(reading.seconds), label: Text("Time"))
        }
        .padding(.horizontal, Space.s5)
        .padding(.vertical, Space.s3)
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.xl))
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }

    private func figure(_ value: String, label: Text) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: value).font(.topsetTitle2).monospacedDigit().foregroundStyle(Palette.ink)
            label.font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .combine)
    }
}
