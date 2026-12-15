import Foundation
import SwiftUI

/// "FRI" over "18": the date at the start of a row about a day.
public struct DateTile: View {
    private let date: Date
    private let highlighted: Bool
    /// A day's place in a program on any days, shown as "DAY 3" in place of the date.
    private let place: Int?

    /// - Parameter highlighted: today, in the accent colour.
    public init(date: Date, highlighted: Bool = false) {
        self.date = date
        self.highlighted = highlighted
        place = nil
    }

    /// "DAY 3": a day of a program on any days, which has no date of its own.
    public init(place: Int, highlighted: Bool = false) {
        date = .now
        self.highlighted = highlighted
        self.place = place
    }

    public var body: some View {
        VStack(spacing: 0) {
            if let place {
                Text("Day").font(.topsetMicro).textCase(.uppercase)
                    .foregroundStyle(highlighted ? Palette.accentText : Palette.ink2)
                Text(verbatim: "\(place)").numberStyle(.sm).foregroundStyle(Palette.ink)
            } else {
                Text(date, format: .dateTime.weekday(.abbreviated))
                    .font(.topsetMicro).textCase(.uppercase)
                    .foregroundStyle(highlighted ? Palette.accentText : Palette.ink2)
                Text(date, format: .dateTime.day()).numberStyle(.sm).foregroundStyle(Palette.ink)
            }
        }
        .frame(width: 40)
        // A 40 pt tile: past xxxLarge "TUE" breaks a letter per line. The row
        // beside it carries the date for VoiceOver.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityHidden(true)
    }
}
