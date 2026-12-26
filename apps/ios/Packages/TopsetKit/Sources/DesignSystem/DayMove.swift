import SwiftUI

/// A day that could move: a calendar leaf for the day it is, and a blue one
/// for the day it would be. It says nothing to VoiceOver: the question beside it does.
public struct DayMove: View {
    private let from: Date
    private let to: Date

    public init(from: Date, to: Date) {
        self.from = from
        self.to = to
    }

    public var body: some View {
        HStack(spacing: Space.s2) {
            leaf(from, isNew: false)
            Image(systemName: "chevron.right").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink3)
            leaf(to, isNew: true)
        }
        .inFixedShape()
        .accessibilityHidden(true)
    }

    private func leaf(_ day: Date, isNew: Bool) -> some View {
        VStack(spacing: 0) {
            Text(day, format: .dateTime.month(.abbreviated)).font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(isNew ? Color.white : Palette.ink2)
                .frame(maxWidth: .infinity, minHeight: 20)
                .background(isNew ? Palette.accent : Palette.fillControl)
            Text(day, format: .dateTime.day()).font(.topsetTitle1).monospacedDigit()
                .foregroundStyle(isNew ? Palette.ink : Palette.ink2)
            Text(day, format: .dateTime.weekday(.abbreviated)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                .padding(.bottom, Space.s1)
        }
        .frame(width: 64)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.md))
        .clipShape(.rect(cornerRadius: Radius.md))
        .overlay { RoundedRectangle(cornerRadius: Radius.md).strokeBorder(Palette.separator, lineWidth: 1) }
    }
}

#Preview {
    DayMove(from: .now, to: .now.addingTimeInterval(7 * 86_400)).padding().background(Palette.surface1)
}
