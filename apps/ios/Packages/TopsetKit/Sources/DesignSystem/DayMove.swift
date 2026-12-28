import SwiftUI

/// A day that could move: a blue calendar leaf for the day it would be, over the grey one
/// for the day it is. It says nothing to VoiceOver: the question beside it does.
struct DayMove: View {
    let from: Date
    let to: Date

    var body: some View {
        leaf(to, isNew: true)
            .rotationEffect(.degrees(3))
            .background { leaf(from, isNew: false).rotationEffect(.degrees(-7)).offset(x: -34, y: -10) }
            .inFixedShape()
            // A leaf is paper: white on the picture in dark mode too.
            .environment(\.colorScheme, .light)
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
        .frame(width: 66)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.md))
        .clipShape(.rect(cornerRadius: Radius.md))
        .shadow(color: .black.opacity(0.22), radius: 5, y: 3)
    }
}

#Preview {
    DayMove(from: .now, to: .now.addingTimeInterval(7 * 86_400)).padding(Space.s6)
}
