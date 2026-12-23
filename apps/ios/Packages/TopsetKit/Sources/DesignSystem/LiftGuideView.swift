import SwiftUI

/// A lift's cues, what to do if it goes wrong, and where it all comes from,
/// each in one card. Sits in a sheet mid-workout and on the lift's own page
/// before it has any history. Needs a navigation stack around it: the last
/// row pushes the coaches' articles.
public struct LiftGuideView: View {
    private let guide: LiftGuide

    public init(_ guide: LiftGuide) {
        self.guide = guide
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            rows(guide.cues.count) { index in
                let step = guide.cues[index]
                words(phase: step.phase, title: step.cue, text: step.why, coach: guide.coach(of: step))
            }
            if !guide.fixes.isEmpty {
                Text("If it goes wrong").font(.topsetTitle3).foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Space.s1)
                rows(guide.fixes.count) { index in
                    let fix = guide.fixes[index]
                    words(title: fix.problem, text: fix.fix, coach: guide.coach(of: fix))
                }
            }
            NavigationLink {
                LiftGuideSources(sources: guide.sources)
            } label: {
                HStack(spacing: Space.s3) {
                    Text("Where these come from").font(.topsetBody).foregroundStyle(Palette.ink)
                    Spacer(minLength: 0)
                    Chevron()
                }
                .padding(.horizontal, Space.s4)
                .padding(.vertical, Space.s3)
                .frame(minHeight: HitTarget.min)
                .contentShape(.rect)
                .cardSurface()
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func rows(_ count: Int, @ViewBuilder row: @escaping (Int) -> some View) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { index in
                if index > 0 { Divider().padding(.leading, Space.s4) }
                row(index)
            }
        }
        .cardSurface()
    }

    private func words(phase: String? = nil, title: String, text: String, coach: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if let phase {
                Text(verbatim: phase).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text(verbatim: text).font(.subheadline).foregroundStyle(Palette.ink2)
            Text(verbatim: coach).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                .padding(.top, Space.s1)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }
}

/// The articles and videos a lift's cues come from, each opening the
/// coach's own page.
struct LiftGuideSources: View {
    let sources: [LiftGuide.Source]

    var body: some View {
        ScrollView {
            SceneCard(
                "front-rack-carry", title: Text("Coaches who teach it best"),
                detail: Text("Each opens on the coach's own page."), size: .strip
            )
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s3)
            VStack(spacing: 0) {
                ForEach(Array(sources.enumerated()), id: \.element.url) { index, source in
                    if index > 0 { Divider().padding(.leading, Space.s4) }
                    Link(destination: source.url) {
                        HStack(spacing: Space.s3) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: source.coach).font(.topsetHeadline).foregroundStyle(Palette.ink)
                                Text(verbatim: source.title).font(.subheadline).foregroundStyle(Palette.ink2)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 0)
                            Chevron()
                        }
                        .padding(.horizontal, Space.s4)
                        .padding(.vertical, Space.s3)
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Where these come from")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            if let guide = LiftGuide.of("barbell-bench-press") { LiftGuideView(guide).padding() }
        }
        .background(Palette.bg)
    }
}
