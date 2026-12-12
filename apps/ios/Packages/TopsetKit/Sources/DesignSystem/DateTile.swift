import Foundation
import SwiftUI

/// "FRI" over "18": the date at the start of a row about a day.
public struct DateTile: View {
    private let date: Date
    private let highlighted: Bool

    /// - Parameter highlighted: today, in the accent colour.
    public init(date: Date, highlighted: Bool = false) {
        self.date = date
        self.highlighted = highlighted
    }

    public var body: some View {
        VStack(spacing: 0) {
            Text(date, format: .dateTime.weekday(.abbreviated))
                .font(.topsetMicro).textCase(.uppercase)
                .foregroundStyle(highlighted ? Palette.accentText : Palette.ink2)
            Text(date, format: .dateTime.day()).numberStyle(.sm).foregroundStyle(Palette.ink)
        }
        .frame(width: 40)
        .accessibilityHidden(true)
    }
}
