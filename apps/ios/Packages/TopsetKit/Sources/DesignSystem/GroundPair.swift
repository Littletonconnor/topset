import SwiftUI

/// Two facts on the ground under a page's picture: the one it shows now, and what it is set against.
public struct GroundPair: View {
    private let now: String
    private let aim: String?

    public init(_ now: String, _ aim: String? = nil) {
        self.now = now
        self.aim = aim
    }

    public var body: some View {
        SideBySide(alignment: .firstTextBaseline) {
            Text(verbatim: now).fontWeight(.semibold)
        } trailing: {
            if let aim { Text(verbatim: aim).multilineTextAlignment(.trailing) }
        }
        .monospacedDigit()
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Space.s5)
        .accessibilityElement(children: .combine)
    }
}
