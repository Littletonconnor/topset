import SwiftUI

/// A section label with its ⓘ at the trailing edge: the header of a section
/// whose topic has an info sheet.
public struct InfoHeader: View {
    private let title: LocalizedStringKey
    private let topic: InfoTopic

    public init(_ title: LocalizedStringKey, topic: InfoTopic) {
        self.title = title
        self.topic = topic
    }

    public var body: some View {
        HStack(alignment: .center, spacing: Space.s2) {
            SectionLabel(title)
            Spacer(minLength: Space.s2)
            InfoButton(topic)
        }
    }
}

#Preview {
    InfoHeader("Sets per muscle, per week", topic: .weeklySets)
        .padding()
        .background(Palette.bg)
}
