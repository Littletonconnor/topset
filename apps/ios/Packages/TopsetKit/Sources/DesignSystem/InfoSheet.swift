import SwiftUI

/// The native sheet behind an ⓘ button: the topic's answer, its parts, then
/// its sources. Opens at the medium detent; drag up for the research. Swipe
/// down or the system close button dismisses it; nothing here needs a Done.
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
                    answer
                    ForEach(topic.parts) { part in
                        VStack(alignment: .leading, spacing: Space.s1) {
                            SectionLabel(verbatim: part.label)
                            Text(verbatim: part.body)
                                .font(.topsetCallout)
                                .foregroundStyle(Palette.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    if !topic.sources.isEmpty { sources }
                }
                .padding(.horizontal, Space.s5)
                .padding(.top, Space.s1)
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

    private var answer: some View {
        let answer = topic.answer
        return Text("\(answer.lead)\(Text(verbatim: answer.bold).fontWeight(.bold))\(answer.tail)")
            .font(.topsetBody)
            .foregroundStyle(Palette.ink)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(Text(verbatim: answer.text))
    }

    private var sources: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            SectionLabel("Research")
            VStack(spacing: 0) {
                ForEach(Array(topic.sources.enumerated()), id: \.element.id) { index, source in
                    if index > 0 { Divider().overlay(Palette.separator) }
                    if let url = source.url {
                        Link(destination: url) {
                            HStack(spacing: Space.s3) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: source.authors).font(.topsetFootnote).foregroundStyle(Palette.ink)
                                    Text(verbatim: source.detail).font(.caption).foregroundStyle(Palette.ink2)
                                }
                                Spacer(minLength: Space.s2)
                                Image(glyph: "arrow.up.forward.app")
                                    .font(.footnote)
                                    .foregroundStyle(Palette.ink3)
                                    .accessibilityHidden(true)
                            }
                            .padding(.horizontal, Space.s4)
                            .padding(.vertical, Space.s3)
                            .frame(minHeight: HitTarget.min)
                            .contentShape(.rect)
                        }
                    }
                }
            }
            .cardSurface()
        }
    }
}

#Preview {
    Color.clear.sheet(isPresented: .constant(true)) { InfoSheet(.weeklySets) }
}
