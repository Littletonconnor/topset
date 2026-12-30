import Foundation
import SwiftUI

/// A form row with a typed number on the right: "Heaviest   100 lb",
/// "Sets   4". The number pad opens on tap, so there are no minus and plus
/// buttons. Typing can't go above `range`; the low end is held when typing
/// ends, so a field can be cleared and typed again. The keyboard has a Done.
public struct NumberField: View {
    private let title: LocalizedStringKey
    private let unit: String?
    private let decimals: Bool
    private let range: ClosedRange<Double>
    @Binding private var value: Double
    @FocusState private var focused: Bool

    /// A number that can take a decimal, such as a weight. `scale` turns the
    /// stored value into the one shown: a load kept in pounds and read in
    /// kilograms passes 0.45359237 and "kg". `range` is in stored units.
    public init(
        _ title: LocalizedStringKey, value: Binding<Double>, unit: String?, scale: Double = 1,
        in range: ClosedRange<Double>
    ) {
        self.title = title
        self.unit = unit
        let shown = (range.lowerBound * scale)...(range.upperBound * scale)
        self.range = shown
        decimals = true
        // The top of the range holds while typing: more digits only make it bigger.
        _value = Binding(
            get: { value.wrappedValue * scale },
            set: { value.wrappedValue = min($0.isFinite ? $0 : shown.lowerBound, shown.upperBound) / scale }
        )
    }

    /// A count, such as sets, reps or weeks.
    public init(_ title: LocalizedStringKey, count: Binding<Int>, unit: String? = nil, in range: ClosedRange<Int>) {
        self.title = title
        self.unit = unit
        let bounds = Double(range.lowerBound)...Double(range.upperBound)
        self.range = bounds
        decimals = false
        // Clamped as it is typed, so a long run of digits can't overflow Int.
        _value = Binding(
            get: { Double(count.wrappedValue) },
            set: { count.wrappedValue = Int(min(max($0.isFinite ? $0 : 0, bounds.lowerBound), bounds.upperBound)) }
        )
    }

    public var body: some View {
        LabeledContent(title) {
            HStack(spacing: Space.s1) {
                TextField(title, value: $value, format: .number.precision(.fractionLength(0...(decimals ? 2 : 0))))
                    .keyboardType(decimals ? .decimalPad : .numberPad)
                    // A number has no spelling to check, and a double tap on one held the screen while iOS guessed.
                    .autocorrectionDisabled()
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink)
                    .focused($focused)
                    .fixedSize()
                if let unit {
                    Text(verbatim: unit).foregroundStyle(Palette.ink2)
                }
            }
        }
        .contentShape(.rect)
        .onTapGesture { focused = true }
        .toolbar {
            if focused {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focused = false }.fontWeight(.semibold)
                }
            }
        }
        .onChange(of: focused) { _, isFocused in
            if !isFocused { value = min(max(value, range.lowerBound), range.upperBound) }
        }
    }
}
