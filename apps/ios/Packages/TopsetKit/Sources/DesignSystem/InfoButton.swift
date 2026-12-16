import SwiftUI

/// The ⓘ at the trailing end of a section header or card title. Opens the
/// topic's `InfoSheet`. At most one per section and two per screen, never on
/// a row and never where a tap logs a set.
public struct InfoButton: View {
    private let topic: InfoTopic
    @State private var showing = false

    public init(_ topic: InfoTopic) {
        self.topic = topic
    }

    public var body: some View {
        Button {
            showing = true
        } label: {
            Image(systemName: "info.circle")
                .font(.body)
                .foregroundStyle(Palette.ink2)
                .frame(width: HitTarget.min, height: HitTarget.min, alignment: .trailing)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // The 44 pt tap area overhangs the header instead of making it taller.
        .padding(.vertical, -Space.s3)
        .accessibilityLabel(Text(verbatim: String(localized: "About \(topic.title.lowercased())")))
        .sheet(isPresented: $showing) { InfoSheet(topic) }
    }
}

#Preview {
    InfoButton(.weeklySets)
        .padding()
        .background(Palette.bg)
}
