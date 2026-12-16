import SwiftUI

extension EnvironmentValues {
    /// Where cards and the screens they open meet for a zoom: set once, at
    /// the app's root, so a card in one feature and a screen in another share it.
    @Entry public var zoomNamespace: Namespace.ID?
}

extension View {
    /// Marks the card a screen zooms out of, as Photos, Fitness and the App
    /// Store do. Nil, or no namespace set, leaves the card as it is.
    public func zoomSource(_ id: String?) -> some View {
        modifier(ZoomSource(id: id))
    }

    /// Opens this sheet or cover by zooming out of the card marked with the
    /// same id, and closes it back into the card. Pass nil for the system's
    /// usual slide: when nothing was tapped, or Reduce Motion is on. Keep the
    /// id fixed while the screen is open; changing it rebuilds the screen.
    public func zoomFrom(_ id: String?) -> some View {
        modifier(ZoomDestination(id: id))
    }
}

private struct ZoomSource: ViewModifier {
    let id: String?
    @Environment(\.zoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if let id, let namespace {
            content.matchedTransitionSource(id: id, in: namespace)
        } else {
            content
        }
    }
}

private struct ZoomDestination: ViewModifier {
    let id: String?
    @Environment(\.zoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if let id, let namespace {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            content
        }
    }
}
