import SwiftUI

/// The one toast: a glass bar above the screen's bottom bar that offers the
/// way back from a change that just happened. It never confirms success,
/// carries an error or makes an offer; those stay in place, in a `Notice`
/// or in an action sheet. Put it on a screen with `.toast($message)`.
public struct ToastMessage: Equatable, Identifiable {
    public enum Kind: Sendable {
        /// After a change you made: no glyph, Undo.
        case undo
        /// Right after an undo: Redo.
        case redo
        /// Topset's rules changed something you didn't touch: the Stack
        /// glyph, a why line and Undo.
        case topset
    }

    public let id = UUID()
    public let kind: Kind
    /// What changed, result first: "Finding cleared", "Working sets now 185 lb".
    public let text: String
    /// Why, for `.topset` only: one short sentence.
    public let because: String?
    let action: () -> Void

    /// After a change you made with one tap: "Saved as version 4".
    public static func undo(_ text: String, undo: @escaping () -> Void) -> ToastMessage {
        ToastMessage(kind: .undo, text: text, because: nil, action: undo)
    }

    /// Right after an undo: "Undone. Saved as version 5."
    public static func redo(_ text: String, redo: @escaping () -> Void) -> ToastMessage {
        ToastMessage(kind: .redo, text: text, because: nil, action: redo)
    }

    /// Topset changed something on its own, and why.
    public static func topset(_ text: String, because: String?, undo: @escaping () -> Void) -> ToastMessage {
        ToastMessage(kind: .topset, text: text, because: because, action: undo)
    }

    /// The one verb.
    public var actionTitle: String {
        kind == .redo ? String(localized: "Redo") : String(localized: "Undo")
    }

    /// How long it stays untouched: long enough to pick the phone up off a bench.
    public var seconds: Int { because == nil ? 6 : 8 }

    /// What VoiceOver says when it arrives.
    public var announcement: String {
        let lines = [text, because].compactMap { $0 }.map { $0.hasSuffix(".") ? $0 : $0 + "." }
        return (lines + [String(localized: "\(actionTitle) available.")]).joined(separator: " ")
    }

    public static func == (lhs: ToastMessage, rhs: ToastMessage) -> Bool { lhs.id == rhs.id }
}

extension View {
    /// Shows `message` above this view's bottom edge: apply it before the
    /// screen's `.safeAreaBar` dock, so the toast sits 8 pt above the dock
    /// and never on it. `onGone` runs when it leaves without its action, so
    /// a change that waits for the toast (a cleared finding) is kept.
    public func toast(_ message: Binding<ToastMessage?>, onGone: @escaping () -> Void = {}) -> some View {
        modifier(ToastPlacement(message: message, onGone: onGone))
    }
}

private struct ToastPlacement: ViewModifier {
    @Binding var message: ToastMessage?
    let onGone: () -> Void

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let shown = message {
                    Toast(message: shown) { acted in
                        if !acted { onGone() }
                        if message?.id == shown.id { message = nil }
                    }
                    .id(shown.id)
                    .padding(.horizontal, Space.s4)
                    .padding(.bottom, Space.s2)
                    .motionTransition(.slide(.bottom))
                }
            }
            .motion(message == nil ? .exit : .enter, value: message?.id)
    }
}

/// The bar itself. `onClose(true)` after its action, `onClose(false)` when it
/// times out, is swiped away or is dismissed by VoiceOver.
struct Toast: View {
    let message: ToastMessage
    let onClose: (Bool) -> Void

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var touching = false
    @State private var drag: CGFloat = 0
    @State private var acted = 0

    /// One line: the pill's 44 pt target plus 4 pt above and below.
    static let height = HitTarget.min + 2 * Space.s1

    private var stacked: Bool { typeSize.isAccessibilitySize }
    private var twoLines: Bool { message.because != nil || stacked }

    var body: some View {
        let layout =
            stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s3))
            : AnyLayout(HStackLayout(spacing: Space.s3))
        layout {
            HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                if message.kind == .topset {
                    ToastMark().alignmentGuide(.firstTextBaseline) { $0[.bottom] - 3 }
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: message.text).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if let because = message.because {
                        Text(verbatim: because).font(.subheadline).foregroundStyle(Palette.ink2)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            if !stacked { Spacer(minLength: Space.s2) }
            Button {
                acted += 1
                message.action()
                onClose(true)
            } label: {
                Text(message.actionTitle).frame(maxWidth: stacked ? .infinity : nil)
            }
            .buttonStyle(.pillProminent)
            .accessibilityHidden(true)
        }
        .padding(.leading, Space.s5)
        .padding(.trailing, stacked ? Space.s5 : Space.s2)
        .padding(.vertical, twoLines ? Space.s3 : Space.s1)
        .frame(maxWidth: .infinity, minHeight: Self.height, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: twoLines ? Radius.xl : Self.height / 2))
        .offset(y: max(0, drag))
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    touching = true
                    drag = value.translation.height
                }
                .onEnded { value in
                    touching = false
                    if value.translation.height > 24 {
                        onClose(false)
                    } else {
                        Motion.animate(.tap) { drag = 0 }
                    }
                }
        )
        // The clock stops while a finger is on it, and never runs under VoiceOver.
        .task(id: touching) {
            guard !touching, !voiceOver else { return }
            try? await Task.sleep(for: .seconds(message.seconds))
            guard !Task.isCancelled else { return }
            onClose(false)
        }
        .onAppear {
            AccessibilityNotification.Announcement(message.announcement).post()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text(message.actionTitle))
        .accessibilityAction {
            acted += 1
            message.action()
            onClose(true)
        }
        .accessibilityAction(.escape) { onClose(false) }
        // Your own change already had its tap; one Topset made is felt once.
        .sensoryFeedback(trigger: message.id) { _, _ in message.kind == .topset ? .impact(weight: .light) : nil }
        .sensoryFeedback(.selection, trigger: acted)
    }
}

/// Three bars, the top one blue: Topset made this change.
private struct ToastMark: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 2.5) {
            Capsule().fill(Palette.accent).frame(width: 9, height: 4)
            Capsule().fill(Palette.ink2).frame(width: 14, height: 4)
            Capsule().fill(Palette.ink2).frame(width: 19, height: 4)
        }
        .frame(width: 22, height: 22)
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: Space.s3) {
        Toast(message: .undo("Finding cleared") {}) { _ in }
        Toast(message: .topset("Working sets now 185", because: "Last warm-up had 3 reps left.") {}) { _ in }
        Toast(message: .redo("Undone. Saved as version 5.") {}) { _ in }
    }
    .padding(Space.s4)
    .background(Palette.bg)
}
