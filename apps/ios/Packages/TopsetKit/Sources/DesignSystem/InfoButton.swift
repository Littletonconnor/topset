import SwiftUI

/// The ⓘ button that opens a topic's `InfoSheet`. It draws 28 pt, to sit in a
/// section header, and takes taps across a full 44 pt hit target.
public struct InfoButton: View {
    private let topic: InfoTopic
    @State private var shows = false

    public init(_ topic: InfoTopic) {
        self.topic = topic
    }

    public var body: some View {
        Button {
            shows = true
        } label: {
            Image(glyph: "info.circle")
                .font(.body)
                .foregroundStyle(Palette.ink2)
                .frame(width: 28, height: 28, alignment: .trailing)
                .contentShape(.rect.inset(by: -(HitTarget.min - 28) / 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: topic.buttonLabel))
        .sheet(isPresented: $shows) { InfoSheet(topic) }
    }
}
