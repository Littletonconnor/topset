import DesignSystem
import SwiftUI
import Training

/// A time typed on the number pad, digits filling m:ss from the right: 4 5 0 0
/// is 45:00. The field itself keeps only the digits and the time is drawn over
/// it. Writing "45:00" back into the field after each key lost the digits typed
/// before iOS took the change, so 1:30:00 typed fast was saved as 0:13.
struct TimeField: View {
    /// What was typed, "4500"; `TimeDigits.typed` reads it.
    @Binding var typed: String

    /// What the field holds on to: a key past the longest time is dropped.
    static func kept(_ typed: String) -> String {
        typed.count > TimeDigits.maxDigits ? TimeDigits.typed(typed) : typed
    }

    var body: some View {
        let digits = TimeDigits.typed(typed)
        TextField("Time", text: $typed, prompt: Text(verbatim: ""))
            .keyboardType(.numberPad)
            .autocorrectionDisabled()
            .multilineTextAlignment(.trailing)
            // Its digits are hidden and its cursor isn't: at the right edge, it stands after the time.
            .foregroundStyle(.clear)
            // A tap on the digits would put the cursor among them, where nobody can see it.
            .allowsHitTesting(false)
            .accessibilityValue(Text(verbatim: TimeDigits.text(digits)))
            .overlay(alignment: .trailing) {
                Text(verbatim: digits.isEmpty ? "0:00" : TimeDigits.text(digits))
                    .monospacedDigit()
                    .foregroundStyle(digits.isEmpty ? Palette.ink2 : Palette.ink)
                    .padding(.trailing, 2)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .onChange(of: typed) { _, now in
                let kept = Self.kept(now)
                if kept != now { typed = kept }
            }
    }
}
