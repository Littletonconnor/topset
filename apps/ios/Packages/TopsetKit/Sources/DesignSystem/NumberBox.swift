import Foundation
import SwiftUI

/// A number in a box to tap and type over, for a table of them: "65 %",
/// "5+". A number out of range waits until it is typed out; leaving the box
/// brings back the last one that fits. The keyboard has a Done.
public struct NumberBox: View {
    private let name: LocalizedStringKey
    private let shown: String
    private let unit: String?
    private let range: ClosedRange<Double>
    private let onType: (Double) -> Void
    /// What is in the box while it is typed in; nil the rest of the time.
    @State private var typed: String?
    @FocusState private var focused: Bool

    /// - Parameters:
    ///   - name: what VoiceOver calls the box, which has no title of its own.
    ///   - shown: the number as it reads when nobody is typing, such as "5+" or "8–10".
    ///   - range: the numbers it takes, in the units shown.
    public init(
        _ name: LocalizedStringKey, shown: String, unit: String?, in range: ClosedRange<Double>,
        onType: @escaping (Double) -> Void
    ) {
        self.name = name
        self.shown = shown
        self.unit = unit
        self.range = range
        self.onType = onType
    }

    public var body: some View {
        HStack(spacing: 2) {
            TextField(name, text: text)
                .keyboardType(unit == nil ? .numberPad : .decimalPad)
                .autocorrectionDisabled()
                .multilineTextAlignment(.center)
                .font(.topsetHeadline).monospacedDigit()
                .foregroundStyle(Palette.ink)
                .focused($focused)
                .fixedSize()
            if let unit {
                Text(verbatim: unit).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.sm)
                .strokeBorder(focused ? Palette.accent : .clear, lineWidth: 2)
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
        .onChange(of: focused) { _, isFocused in typed = isFocused ? Self.digits(of: shown) : nil }
    }

    private var text: Binding<String> {
        Binding(
            get: { typed ?? shown },
            set: { new in
                typed = new
                if let number = Self.number(new), range.contains(number) { onType(number) }
            })
    }

    /// The number a lifter typed, with either decimal mark; nil while it isn't one.
    static func number(_ text: String) -> Double? {
        Double(text.replacing(",", with: "."))
    }

    /// What typing starts from: the number alone, or an empty box for a range like "8–10".
    static func digits(of shown: String) -> String {
        let plain = shown.hasSuffix("+") ? String(shown.dropLast()) : shown
        return number(plain) == nil ? "" : plain
    }
}
