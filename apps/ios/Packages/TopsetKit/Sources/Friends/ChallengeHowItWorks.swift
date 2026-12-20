import Contracts
import DesignSystem
import SwiftUI

/// "How a duel works": three numbered steps. Shown once per kind in an
/// invite or on top of a new challenge, and any time from ⓘ.
struct ChallengeHowItWorks: View {
    let kind: ChallengeKind
    var showsHeading = true

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if showsHeading {
                Text(verbatim: ChallengeGuide.heading(kind)).font(.topsetHeadline).foregroundStyle(Palette.ink)
            }
            ForEach(Array(ChallengeGuide.steps(kind).enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                    Text(verbatim: "\(index + 1)")
                        .font(.topsetFootnote.weight(.semibold))
                        .foregroundStyle(Palette.onAccent)
                        .frame(width: 22, height: 22)
                        .background(Palette.accent, in: .circle)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: step.title).font(.topsetBody).foregroundStyle(Palette.ink)
                        Text(verbatim: step.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// The same steps in their own sheet, from ⓘ on a challenge.
struct ChallengeRulesSheet: View {
    let kind: ChallengeKind
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(verbatim: ChallengeGuide.line(kind)).font(.topsetBody).foregroundStyle(Palette.ink2)
                    ChallengeHowItWorks(kind: kind, showsHeading: false)
                }
                .padding(Space.s4)
            }
            .background(Palette.bg)
            .navigationTitle(ChallengeGuide.heading(kind))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

/// The steps once on a challenge's page, for a kind the reader hasn't
/// played before; ✕ puts it away for that kind, and ⓘ keeps them a tap away.
struct ChallengeTipCard: View {
    let kind: ChallengeKind
    let onClose: () -> Void

    var body: some View {
        ChallengeHowItWorks(kind: kind)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.s4)
            .overlay(alignment: .topTrailing) {
                Button("Close", systemImage: "xmark", action: onClose)
                    .labelStyle(.iconOnly)
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(Palette.ink2)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .cardSurface()
    }
}
