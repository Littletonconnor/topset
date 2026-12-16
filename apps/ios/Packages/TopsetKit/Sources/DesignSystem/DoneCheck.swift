import SwiftUI

/// The one check for something finished: a set, a day, a step. A 28 pt blue
/// circle with a white check, or an empty ring while it waits. Sits in a
/// fixed frame, so ticking it never moves the row. A marker, never tappable
/// on its own.
public struct DoneCheck: View {
    private let isDone: Bool
    private let size: CGFloat

    public init(_ isDone: Bool = true, size: CGFloat = 28) {
        self.isDone = isDone
        self.size = size
    }

    public var body: some View {
        ZStack {
            Circle().strokeBorder(Palette.surface3, lineWidth: 2).opacity(isDone ? 0 : 1)
            Circle().fill(Palette.accent).opacity(isDone ? 1 : 0)
            Image(systemName: "checkmark")
                .font(.system(size: size * 0.5, weight: .bold))
                .foregroundStyle(Palette.onAccent)
                .opacity(isDone ? 1 : 0)
        }
        .frame(width: size, height: size)
        .motion(.tap, value: isDone)
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        DoneCheck()
        DoneCheck(false)
    }
    .padding()
    .background(Palette.surface1)
}
