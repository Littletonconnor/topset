import SwiftUI

/// A solid surface for content. Cards never use glass: glass is only for
/// controls that float above content (the tab bar, the dock, back buttons).
public struct Card<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content
            .padding(Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg))
    }
}

#Preview {
    Card {
        Text("Push A").font(.topsetTitle2)
    }
    .padding()
    .background(Palette.bg)
}
