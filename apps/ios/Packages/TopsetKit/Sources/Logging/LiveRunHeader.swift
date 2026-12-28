import DesignSystem
import SwiftUI
import Training

/// Over the picture: the way back to the app, what this is, and on the right
/// only what needs a look or a tap: Paused, Weak GPS, Location off, and on a
/// treadmill Edit, which asks for the speed while the phone feels no steps.
struct LiveRunHeader: View {
    let reading: LiveRunReading
    let activity: CardioActivity
    let locationDenied: Bool
    let light: TrailLight
    /// The name shows over the lifter's sky only: the map and the trail fill theirs.
    let hasTitle: Bool
    /// Asks for the treadmill's own speed or distance; nil outdoors.
    let onEdit: ((TreadmillEntry) -> Void)?
    /// Puts the run away, still tracking; nil where it can't come back.
    let onPutAway: (() -> Void)?

    var body: some View {
        HStack(spacing: Space.s2) {
            if let onPutAway {
                Button(action: onPutAway) {
                    Image(systemName: "chevron.down").font(.topsetHeadline).foregroundStyle(Palette.accentText)
                        .frame(width: HitTarget.min, height: HitTarget.min)
                        .background(Palette.surface2, in: .circle)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Use the app while you go")
            } else {
                corner
            }
            Text(verbatim: activity.title).font(.topsetHeadline).maxLines(1).minimumScaleFactor(0.7)
                .opacity(hasTitle ? 1 : 0)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            trailing
        }
        .inFixedShape()
        .onSky(light)
    }

    @ViewBuilder private var trailing: some View {
        if let status { Text(status).font(.topsetCallout).onGround(light) }
        if let onEdit {
            if reading.stepsQuiet {
                Button {
                    onEdit(.speed)
                } label: {
                    TreadmillPill(title: "Set speed")
                }
                .buttonStyle(.plain)
            } else {
                TreadmillEditMenu(onEdit: onEdit)
            }
        } else if status == nil {
            corner
        }
    }

    /// As wide as the button across from it, so the name stays in the middle.
    private var corner: some View {
        Color.clear.frame(width: HitTarget.min, height: HitTarget.min)
    }

    private var status: LocalizedStringKey? {
        if reading.paused { return "Paused" }
        if activity.measure != .gps { return nil }
        if locationDenied { return "Location off" }
        return reading.weakSignal ? "Weak GPS" : nil
    }
}

/// A word that taps, solid so it reads over any picture.
struct TreadmillPill: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title).font(.topsetHeadline).foregroundStyle(.tint)
            .lineLimit(1)
            .inFixedShape()
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.min)
            .background(Palette.surface2, in: .capsule)
            .contentShape(.capsule)
    }
}
