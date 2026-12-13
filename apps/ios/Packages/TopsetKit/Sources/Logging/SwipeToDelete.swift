import DesignSystem
import SwiftUI

/// Swipe a set left to show Delete, as in a system list; a full swipe
/// deletes at once. Only a sideways drag counts, so the page still scrolls.
struct SwipeToDelete: ViewModifier {
    let onDelete: (() -> Void)?

    @State private var offset: CGFloat = 0
    private static let width: CGFloat = 88

    func body(content: Content) -> some View {
        if let onDelete {
            content
                .background(Palette.surface1)
                .offset(x: offset)
                .background(alignment: .trailing) {
                    if offset < 0 { deleteButton(onDelete) }
                }
                .clipShape(.rect(cornerRadius: Radius.sm))
                .simultaneousGesture(drag(onDelete))
                .accessibilityAction(named: "Delete set", onDelete)
        } else {
            content
        }
    }

    private func deleteButton(_ onDelete: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy) { offset = 0 }
            onDelete()
        } label: {
            Text("Delete")
                .font(.topsetCallout.weight(.semibold))
                .foregroundStyle(Palette.onAccent)
                .frame(width: max(Self.width, -offset))
                .frame(maxHeight: .infinity)
                .background(Palette.alert)
        }
        .buttonStyle(.plain)
    }

    private func drag(_ onDelete: @escaping () -> Void) -> some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                let start: CGFloat = offset <= -Self.width ? -Self.width : 0
                offset = min(0, start + value.translation.width)
            }
            .onEnded { value in
                let full = value.translation.width < -Self.width * 2.5
                withAnimation(.snappy) {
                    offset = !full && offset < -Self.width / 2 ? -Self.width : 0
                }
                if full { onDelete() }
            }
    }
}
