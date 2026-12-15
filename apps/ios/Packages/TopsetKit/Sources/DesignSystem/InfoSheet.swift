import SwiftUI

/// The sheet an ⓘ button opens: the answer first, up to three short sections,
/// then the research. Opens at half height so the screen stays in view; drag
/// up for the sources. Explains only, so it has a close button and no Done.
public struct InfoSheet: View {
    private let topic: InfoTopic
    @Environment(\.dismiss) private var dismiss

    public init(_ topic: InfoTopic) {
        self.topic = topic
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s5) {
                    Text(verbatim: topic.answer)
                        .font(.topsetBody.weight(.semibold))
                        .foregroundStyle(Palette.ink)
                    ForEach(topic.sections, id: \.self) { section in
                        VStack(alignment: .leading, spacing: Space.s1) {
                            SectionLabel(verbatim: section.label)
                            Text(verbatim: section.text).font(.topsetCallout).foregroundStyle(Palette.ink)
                        }
                    }
                    if !topic.sources.isEmpty {
                        sources
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.s5)
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: topic.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var sources: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Research")
            VStack(spacing: 0) {
                ForEach(Array(topic.sources.enumerated()), id: \.element) { index, source in
                    if index > 0 { Divider().padding(.leading, Space.s4) }
                    row(source)
                }
            }
            .cardSurface()
        }
    }

    @ViewBuilder
    private func row(_ source: InfoSource) -> some View {
        let label = HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: source.authors).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink)
                Text(verbatim: source.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
        if let url = source.url {
            Link(destination: url) { label }.buttonStyle(.plain)
        } else {
            label
        }
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) { InfoSheet(.weeklySets) }
}
