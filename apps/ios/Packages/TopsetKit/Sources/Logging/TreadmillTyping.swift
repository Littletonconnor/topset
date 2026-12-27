import DesignSystem
import SwiftUI
import Training

/// What a treadmill's display can tell mid-run, in metres and metres a second.
public struct TreadmillEdits {
    let onDistance: (Double) -> Void
    let onSpeed: (Double) -> Void

    public init(onDistance: @escaping (Double) -> Void, onSpeed: @escaping (Double) -> Void) {
        self.onDistance = onDistance
        self.onSpeed = onSpeed
    }
}

enum TreadmillEntry {
    case speed, distance
}

/// Edit beside the distance: the treadmill's speed first, which keeps the
/// distance right with the phone put down, then the distance itself.
struct TreadmillEditMenu: View {
    let onEdit: (TreadmillEntry) -> Void

    var body: some View {
        Menu("Edit") {
            Button("Set speed", systemImage: "speedometer") { onEdit(.speed) }
            Button("Set distance", systemImage: "ruler") { onEdit(.distance) }
        }
        .font(.topsetCallout)
        .frame(minWidth: HitTarget.min, minHeight: HitTarget.min, alignment: .trailing)
        .contentShape(.rect)
        .accessibilityLabel(Text("Edit speed or distance"))
    }
}

/// The number pad over the live run, for the treadmill's speed or its distance.
private struct TreadmillTyping: ViewModifier {
    @Binding var entry: TreadmillEntry?
    let track: RunTrack
    let unit: RunUnit
    let edits: TreadmillEdits?
    @State private var text = ""

    func body(content: Content) -> some View {
        content
            .onChange(of: entry) { _, now in
                if let now { text = start(now) }
            }
            .alert("Treadmill speed", isPresented: showing(.speed)) {
                TextField("Speed", text: $text).keyboardType(.decimalPad)
                Button("Save") { if let speed { edits?.onSpeed(speed) } }.disabled(speed == nil)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(unit == .mi ? "In mph, from its display." : "In km/h, from its display.")
            }
            .alert("Treadmill distance", isPresented: showing(.distance)) {
                TextField("Distance", text: $text).keyboardType(.decimalPad)
                Button("Save") { if let metres { edits?.onDistance(metres) } }.disabled(metres == nil)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(unit == .mi ? "In miles, from its display." : "In km, from its display.")
            }
    }

    private var speed: Double? { SpeedTyping.speed(text, unit: unit) }
    private var metres: Double? { DistanceTyping.metres(text, scale: .long) }

    private func start(_ entry: TreadmillEntry) -> String {
        switch entry {
        case .speed: track.beltSpeed.map { SpeedTyping.text($0, unit: unit) } ?? ""
        case .distance: track.metres > 0 ? DistanceTyping.text(track.metres, scale: .long) : ""
        }
    }

    private func showing(_ which: TreadmillEntry) -> Binding<Bool> {
        Binding(
            get: { entry == which },
            set: { if !$0, entry == which { entry = nil } })
    }
}

extension View {
    /// Asks for what the treadmill's display says whenever `entry` is set.
    func treadmillTyping(
        _ entry: Binding<TreadmillEntry?>, track: RunTrack, unit: RunUnit, edits: TreadmillEdits?
    ) -> some View {
        modifier(TreadmillTyping(entry: entry, track: track, unit: unit, edits: edits))
    }
}
