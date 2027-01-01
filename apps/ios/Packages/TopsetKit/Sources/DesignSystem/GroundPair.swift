import SwiftUI

/// Two facts on the ground under a page's picture: the one it shows now, and what it is set against.
public struct GroundPair: View {
    private let now: String
    private let aim: String?

    @Environment(\.dynamicTypeSize) private var typeSize

    public init(_ now: String, _ aim: String? = nil) {
        self.now = now
        self.aim = aim
    }

    public var body: some View {
        SideBySide(alignment: .firstTextBaseline) {
            Text(verbatim: now).fontWeight(.semibold)
        } trailing: {
            if let aim {
                // The largest text puts it on a line of its own, where it starts at the left like the one above.
                Text(verbatim: aim).multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
            }
        }
        .monospacedDigit()
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Space.s5)
        .accessibilityElement(children: .combine)
    }
}
