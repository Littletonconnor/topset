import DesignSystem
import SwiftUI
import Training

/// Edit, beside a distance from steps, or Add distance where a machine or a
/// pool has one the phone can't measure: the lifter types what its display
/// says, during a treadmill run or after, and a treadmill's stride learns from the difference.
struct DistanceFix: View {
    let activity: CardioActivity
    /// 0 when there is none yet.
    let metres: Double
    let onFix: (Double) -> Void
    @State private var typing = false
    @State private var text = ""

    private var scale: DistanceUnit { activity.typedDistance ?? .long }

    var body: some View {
        Button(metres > 0 ? "Edit" : "Add distance") {
            text = metres > 0 ? DistanceTyping.text(metres, scale: scale) : ""
            typing = true
        }
        .font(.topsetCallout)
        .frame(minWidth: HitTarget.min, minHeight: HitTarget.min, alignment: metres > 0 ? .trailing : .leading)
        .contentShape(.rect)
        .accessibilityLabel(metres > 0 ? Text("Edit distance") : Text("Add distance"))
        .alert(title, isPresented: $typing) {
            TextField("Distance", text: $text).keyboardType(.decimalPad)
            Button("Save") { if let typed { onFix(typed) } }.disabled(typed == nil)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(message)
        }
    }

    private var title: LocalizedStringKey { activity.isTreadmill ? "Treadmill distance" : "Distance" }

    private var message: LocalizedStringKey {
        switch (scale.symbol(), activity.isInWater) {
        case (.miles, _): "In miles, from its display."
        case (.kilometres, _): "In km, from its display."
        case (_, true): "In meters: lengths times the pool's length."
        case (_, false): "In meters, from its display."
        }
    }

    private var typed: Double? { DistanceTyping.metres(text, scale: scale) }
}

/// A distance as the lifter types it.
enum DistanceTyping {
    /// "2.41", or "4180" for a rower.
    static func text(_ metres: Double, scale: DistanceUnit) -> String {
        let value = scale.value(ofMetres: metres)
        return scale == .long ? String(format: "%.2f", value) : String(Int(value))
    }

    /// Nil for nothing, zero, or further than anyone goes.
    static func metres(_ text: String, scale: DistanceUnit) -> Double? {
        let typed = Double(text.replacingOccurrences(of: ",", with: "."))
        guard let metres = typed.map({ scale.metres(fromValue: $0) }), metres > 0, metres < 1_600_000 else {
            return nil
        }
        return metres
    }
}
