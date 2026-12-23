import SwiftUI

/// The guide's floating card: which page this is, a title, two short
/// sentences, and Back and Next. It wears the opposite shade to the app, a
/// dark card on a light screen and a raised grey one on a dark screen, so it
/// never reads as part of the screen it talks about. Next is grey until the
/// page's thing was tried, then blue, and works either way. Over the keypad
/// it keeps its words and Skip, with no Back or Next.
struct GuideCard: View {
    let practice: Practice
    let card: Practice.Card
    /// The keypad is up: the words alone, at the top of the screen.
    var isCompact = false

    @AccessibilityFocusState private var titleFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack {
                Text(verbatim: card.step).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                Spacer(minLength: Space.s2)
                if let leave = card.leave {
                    Button(action: practice.onLeave) {
                        Text(verbatim: leave).font(.topsetCallout).foregroundStyle(Palette.ink2)
                            .frame(minWidth: HitTarget.min, minHeight: HitTarget.min, alignment: .trailing)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("guide-leave")
                }
            }
            .frame(minHeight: HitTarget.min)
            Text(verbatim: card.title)
                .font(.topsetTitle2)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
            Text(verbatim: card.text)
                .font(.topsetBody)
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if !isCompact { buttons.padding(.top, Space.s3) }
        }
        .padding(.horizontal, Space.s5)
        .padding(.bottom, isCompact ? Space.s5 : Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Past this size the card would hide the control it points at.
        .dynamicTypeSize(...(isCompact ? DynamicTypeSize.xxLarge : .accessibility2))
        .onChange(of: card.title) { _, title in
            // Each result is read out; VoiceOver is already on the title when the page opens.
            AccessibilityNotification.Announcement("\(title). \(card.text)").post()
        }
        .onAppear { titleFocused = true }
    }

    private var buttons: some View {
        HStack(spacing: Space.s2) {
            if card.hasBack {
                Button(action: practice.onBack) {
                    Image(systemName: "chevron.left")
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                        .frame(width: HitTarget.button, height: HitTarget.button)
                        .background(Palette.fillControl, in: .circle)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
            }
            Button(action: practice.onNext) {
                Text(verbatim: card.next)
                    .font(.topsetHeadline)
                    .foregroundStyle(card.isTried ? Palette.onAccent : Palette.ink)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.button)
                    .background(card.isTried ? Palette.accent : Palette.fillControlStrong, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .motion(.tap, value: card.isTried)
            .accessibilityIdentifier("guide-next")
        }
    }
}
