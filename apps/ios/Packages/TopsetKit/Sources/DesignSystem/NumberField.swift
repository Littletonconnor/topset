import Foundation
import SwiftUI

/// A form row with a typed number on the right: "Heaviest   100 lb",
/// "Sets   4". The number pad opens on tap, so there are no minus and plus
/// buttons. The value is held inside `range` when typing ends.
public struct NumberField: View {
    private let title: LocalizedStringKey
    private let unit: String?
    private let decimals: Bool
    private let range: ClosedRange<Double>
    @Binding private var value: Double
    @FocusState private var focused: Bool

    /// A weight or other number that can take a decimal, such as 2.5 lb.
    public init(
        _ title: LocalizedStringKey, value: Binding<Double>, unit: String? = "lb", in range: ClosedRange<Double>
    ) {
        self.title = title
        self.unit = unit
        self.range = range
        decimals = true
        _value = value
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
        .onChange(of: focused) { _, isFocused in
            if !isFocused { value = min(max(value, range.lowerBound), range.upperBound) }
        }
    }
}
