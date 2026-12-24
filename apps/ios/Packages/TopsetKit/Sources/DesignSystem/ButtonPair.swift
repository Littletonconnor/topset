import SwiftUI

/// An answer's two buttons, Not now and Accept: side by side, or one under
/// the other at the accessibility text sizes, where half a card is too
/// narrow for either label.
public struct ButtonPair<Buttons: View>: View {
    private let buttons: Buttons

    @Environment(\.dynamicTypeSize) private var typeSize

    public init(@ViewBuilder buttons: () -> Buttons) {
        self.buttons = buttons()
    }

    public var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Space.s2)) : AnyLayout(HStackLayout(spacing: Space.s2))
        layout { buttons }
    }
}
