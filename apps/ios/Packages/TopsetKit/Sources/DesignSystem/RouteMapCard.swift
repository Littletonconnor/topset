import MapKit
import SwiftUI

/// Where a finished run, walk, hike or ride went, on an Apple map as wide as
/// the page. A tap opens it over the whole screen, to move around and zoom in.
/// The finished page and a past one both use it, and only when there is a route.
public struct RouteMapCard: View {
    private let lines: [[CLLocationCoordinate2D]]
    private let region: MKCoordinateRegion
    @State private var isOpen = false

    /// - Parameters:
    ///   - lines: a line for each stretch between pauses.
    ///   - region: the whole route, with room around it.
    public init(lines: [[CLLocationCoordinate2D]], region: MKCoordinateRegion) {
        self.lines = lines
        self.region = region
    }

    public var body: some View {
        Button {
            isOpen = true
        } label: {
            map(interactionModes: [])
                .allowsHitTesting(false)
                .frame(height: 240)
                .clipShape(.rect(cornerRadius: Radius.xl))
                .contentShape(.rect(cornerRadius: Radius.xl))
                .accessibilityElement(children: .ignore)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Map of your route"))
        .fullScreenCover(isPresented: $isOpen) {
            NavigationStack {
                map(interactionModes: [.pan, .zoom, .rotate])
                    .navigationTitle("Your route")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) { isOpen = false }
                        }
                    }
            }
        }
    }

    private func map(interactionModes: MapInteractionModes) -> some View {
        Map(initialPosition: .region(region), interactionModes: interactionModes) {
            RouteLines(lines, isFinished: true)
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
    }
}

/// A route on a map: a blue line for each stretch, a green dot where it
/// started and, once it is over, a blue one where it ended.
public struct RouteLines: MapContent {
    private let lines: [[CLLocationCoordinate2D]]
    private let isFinished: Bool

    public init(_ lines: [[CLLocationCoordinate2D]], isFinished: Bool) {
        self.lines = lines
        self.isFinished = isFinished
    }

    public var body: some MapContent {
        ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
            MapPolyline(coordinates: line)
                .stroke(Palette.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
        }
        if let start = lines.first?.first {
            Annotation("Start", coordinate: start) { dot(Palette.statusUp) }
                .annotationTitles(.hidden)
        }
        if isFinished, let finish = lines.last?.last {
            Annotation("Finish", coordinate: finish) { dot(Palette.accent) }
                .annotationTitles(.hidden)
        }
    }

    private func dot(_ color: Color) -> some View {
        Circle().fill(color).frame(width: 14, height: 14)
            .overlay(Circle().stroke(Palette.onAccent, lineWidth: 3))
    }
}
