import DesignSystem
import SwiftUI

/// Swipe a set left to show Delete, as in a system list; a full swipe
/// deletes at once. Only a sideways drag counts, so the page still scrolls.
/// A swipe is never a tap: while the row moves or stands open, its cells
/// take no taps, and a tap on the open row closes it, as in a system list. A
/// drag the system cancels (a scroll that takes over) puts the row back where it rested.
struct SwipeToDelete: ViewModifier {
    let onDelete: (() -> Void)?

    @State private var offset: CGFloat = 0
    /// Whether the row rests open at Delete; changes only when a swipe ends or the row closes.
    @State private var isOpen = false
    /// True from the first move of a drag until it ends or is cancelled, when SwiftUI resets it.
    @GestureState private var dragging = false
    /// True for the moment between a swipe's end and the next tick, so the finger's lift isn't a tap.
    @State private var ending = false
    static let width: CGFloat = 88

    func body(content: Content) -> some View {
        if let onDelete {
            let tappable = Self.isTappable(dragging: dragging, ending: ending, offset: offset)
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
                .onChange(of: dragging) { _, now in
                    guard !now else { return }
                    // A cancelled drag never ends, so put the row back where it rested.
                    // Wait a tick: when the drag did end, its end has run by then.
                    Task { @MainActor in
                        guard !dragging, Self.needsSettling(offset: offset, isOpen: isOpen) else { return }
                        Motion.animate(.tap) { offset = isOpen ? -Self.width : 0 }
                    }
                }
                .accessibilityAction(named: "Delete set", onDelete)
        } else {
            content
        }
    }

    /// The row's cells take taps only while it sits closed and still.
    static func isTappable(dragging: Bool, ending: Bool, offset: CGFloat) -> Bool {
        !dragging && !ending && offset == 0
    }

    /// Whether the row sits off its rest (closed, or open at Delete): after a drag the
    /// system cancelled, which leaves it wherever the finger was.
    static func needsSettling(offset: CGFloat, isOpen: Bool) -> Bool {
        offset != (isOpen ? -width : 0)
    }

    /// Where a swipe leaves the row: open at Delete past half its width,
    /// closed otherwise, and deleted outright past two and a half widths.
    static func settle(offset: CGFloat, translation: CGFloat) -> (offset: CGFloat, deletes: Bool) {
        if translation < -width * 2.5 { return (0, true) }
        return (offset < -width / 2 ? -width : 0, false)
    }

    private func close() {
        isOpen = false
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
            .updating($dragging) { _, state, _ in state = true }
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                offset = min(0, (isOpen ? -Self.width : 0) + value.translation.width)
            }
            .onEnded { value in
                guard offset != 0 || isOpen else { return }
                let end = Self.settle(offset: offset, translation: value.translation.width)
                isOpen = end.offset != 0
                Motion.animate(.tap) { offset = end.offset }
                if end.deletes { onDelete() }
                // The lift of the finger that ends a swipe must not land as a tap on a cell.
                ending = true
                Task { @MainActor in ending = false }
            }
    }
}
