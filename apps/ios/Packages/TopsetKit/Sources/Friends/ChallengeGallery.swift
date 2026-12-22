import Contracts
import DesignSystem
import SwiftUI

/// The empty Challenges screen's games: one card per kind, swiped
/// sideways with the next card peeking, page dots under them, and one line on
/// how invites and scoring work. `current` is the card on screen, which the
/// screen's Start button names.
struct ChallengeGallery: View {
    @Binding var current: ChallengeKind?

    private let kinds = ChallengeGuide.gallery

    var body: some View {
        VStack(spacing: Space.s4) {
            ScrollView(.horizontal) {
                HStack(spacing: Space.s3) {
                    ForEach(kinds, id: \.self) { kind in
                        ChallengeGalleryCard(kind: kind)
                            .containerRelativeFrame(.horizontal) { width, _ in width - Space.s8 - Space.s4 }
                    }
                }
                .scrollTargetLayout()
                // Every card as tall as the tallest, whatever the text size.
                .fixedSize(horizontal: false, vertical: true)
            }
            .contentMargins(.horizontal, Space.s4, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $current)
            .scrollIndicators(.hidden)
            PageDots(count: kinds.count, index: kinds.firstIndex(of: current ?? .week) ?? 0)
            Text("Friends accept on Today. Everyone is scored against their own plan.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Space.s6)
        }
    }
}

/// One game: a picture of its board, its name, how you win, then who plays
/// and for how long.
struct ChallengeGalleryCard: View {
    let kind: ChallengeKind

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            ChallengePicture(kind: kind)
                .frame(height: 92)
                .padding(.bottom, Space.s3)
            Text(verbatim: ChallengeText.kindName(kind))
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
            Text(verbatim: ChallengeGuide.galleryLine(kind))
                .font(.topsetBody)
                .foregroundStyle(Palette.ink2)
            Text(verbatim: ChallengeGuide.galleryDetail(kind))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .padding(.top, Space.s1)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Space.s5)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }
}

/// Which card is on screen, as small dots.
private struct PageDots: View {
    let count: Int
    let index: Int

    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<count, id: \.self) { dot in
                Circle()
                    .fill(dot == index ? Palette.ink : Palette.ink3)
                    .frame(width: 7, height: 7)
            }
        }
        .accessibilityHidden(true)
    }
}
