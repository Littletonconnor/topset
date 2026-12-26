import SwiftUI

/// A lift's cues in one card, then its tips in another. Sits in a sheet
/// mid-workout and on the lift's own page before it has any history.
public struct LiftGuideView: View {
    private let guide: LiftGuide
    private let cue: String?

    /// - Parameter cue: the cue a moving lifter above is on, by its phase.
    public init(_ guide: LiftGuide, cue: String? = nil) {
        self.guide = guide
        self.cue = cue
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            rows(guide.cues.count) { words(guide.cues[$0]) }
            Text("Tips").font(.topsetTitle3).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, Space.s1)
            rows(guide.tips.count) { index in
                Text(verbatim: guide.tips[index]).font(.topsetBody).foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s3)
            }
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

    private func words(_ step: LiftGuide.Step) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: step.phase).font(.topsetFootnote)
                .foregroundStyle(step.phase == cue ? Palette.accentText : Palette.ink2)
                .motion(.fade, value: cue)
            Text(verbatim: step.cue).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text(verbatim: step.why).font(.subheadline).foregroundStyle(Palette.ink2)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ScrollView {
        if let guide = LiftGuide.of("barbell-bench-press") { LiftGuideView(guide).padding() }
    }
    .background(Palette.bg)
}
