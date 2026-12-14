import DesignSystem
import SwiftUI

/// Swipe a set left to show Delete, as in a system list; a full swipe
/// deletes at once. Only a sideways drag counts, so the page still scrolls.
/// A swipe is never a tap: while the row moves or stands open, its cells
/// take no taps, and a tap on the open row closes it, as in a system list.
struct SwipeToDelete: ViewModifier {
    let onDelete: (() -> Void)?

    @State private var offset: CGFloat = 0
    @State private var swiping = false
    static let width: CGFloat = 88

    func body(content: Content) -> some View {
        if let onDelete {
            let tappable = Self.isTappable(swiping: swiping, offset: offset)
            content
                .allowsHitTesting(tappable)
                .background(Palette.surface1)
                .offset(x: offset)
                .overlay {
                    // Catches the touches the cells don't take: a tap closes the row, a drag moves it.
                    if !tappable {
                        Color.clear
                            .contentShape(.rect)
                            .offset(x: offset)
                            .onTapGesture { close() }
                    }
                }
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

    /// The row's cells take taps only while it sits closed and still.
    static func isTappable(swiping: Bool, offset: CGFloat) -> Bool {
        !swiping && offset == 0
    }

    /// Where a swipe leaves the row: open at Delete past half its width,
    /// closed otherwise, and deleted outright past two and a half widths.
    static func settle(offset: CGFloat, translation: CGFloat) -> (offset: CGFloat, deletes: Bool) {
        if translation < -width * 2.5 { return (0, true) }
        return (offset < -width / 2 ? -width : 0, false)
    }

    private func close() {
        Motion.animate(.tap) { offset = 0 }
    }

    private func deleteButton(_ onDelete: @escaping () -> Void) -> some View {
        Button {
            close()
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
                swiping = true
                let start: CGFloat = offset <= -Self.width ? -Self.width : 0
                offset = min(0, start + value.translation.width)
            }
            .onEnded { value in
                guard swiping else { return }
                let end = Self.settle(offset: offset, translation: value.translation.width)
                Motion.animate(.tap) { offset = end.offset }
                if end.deletes { onDelete() }
                // The lift of the finger that ends a swipe must not land as a tap on a cell.
                Task { @MainActor in swiping = false }
            }
    }
}
