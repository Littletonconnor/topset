import DesignSystem
import SwiftUI
import Training

/// Edit, beside a treadmill's distance from steps: the treadmill's own display can
/// replace it, during the run or after, and the stride learns from the difference.
struct TreadmillFix: View {
    let metres: Double
    let onFix: (Double) -> Void
    @State private var typing = false
    @State private var text = ""
    private let scale = DistanceUnit.long

    var body: some View {
        Button("Edit") {
            text = String(format: "%.2f", scale.value(ofMetres: metres))
            typing = true
        }
        .font(.topsetCallout)
        .frame(minWidth: HitTarget.min, minHeight: HitTarget.min, alignment: .trailing)
        .contentShape(.rect)
        .accessibilityLabel(Text("Edit distance"))
        .alert("Treadmill distance", isPresented: $typing) {
            TextField("Distance", text: $text).keyboardType(.decimalPad)
            Button("Save") { if let typed { onFix(typed) } }.disabled(typed == nil)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(RunUnit(.current) == .mi ? "In miles, from its display." : "In km, from its display.")
        }
    }

    private var typed: Double? {
        let value = Double(text.replacingOccurrences(of: ",", with: "."))
        return value.flatMap { $0 > 0 && $0 < 1000 ? scale.metres(fromValue: $0) : nil }
    }
}
