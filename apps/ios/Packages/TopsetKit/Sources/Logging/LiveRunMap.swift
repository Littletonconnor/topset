import DesignSystem
import MapKit
import Store
import SwiftUI
import Training

/// Behind the third page, outdoors only: the route so far on an Apple map over
/// the whole screen, close in at first and moving out as the route grows, so
/// the whole line shows. The map doesn't pan, so a sideways swipe always
/// changes page. The route stays on the phone (`RunRouteFiles`).
struct LiveRunMap: View {
    let track: RunTrack
    /// Where the bar starts on the screen: the route stays above it.
    let barTop: CGFloat
    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var frame: RunMapFrame?

    var body: some View {
        GeometryReader { proxy in
            map.safeAreaPadding(.bottom, max(0, proxy.frame(in: .global).maxY - barTop))
        }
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

/// The third page: distance, mile time and time in a glass bar over the map.
struct LiveRunMapBar: View {
    let reading: LiveRunReading
    /// Where the bar starts on the screen, so the route stays clear of it.
    @Binding var top: CGFloat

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
        .onGeometryChange(for: CGFloat.self) {
            $0.frame(in: .global).minY
        } action: {
            top = $0
        }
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
